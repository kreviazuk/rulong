"""Fetch the pinned, redistributable runtime files once for local builds."""
from hashlib import sha256
from pathlib import Path
import subprocess
import shutil
import sys

CACHE = Path(__file__).resolve().parents[1] / ".tools" / "voice"
CACHE.mkdir(parents=True, exist_ok=True)
LLAMA = "a84db607c060b687e310091d9ecb207885ee0ebd6faf3a4dda09dd91047b7531"
VOSK = "30f26242c4eb449f948e42cb302dd7a686cb29a3423a8367f99ff41780942498"
QWEN = "74a4da8c9fdbcd15bd1f6d01d621410d31c6fc00986f5eb687824e7b93d7a9db"

QWEN3_NAME = "Qwen3-4B-Q4_K_M.gguf"
QWEN3_BYTES = 2497280256
QWEN3 = "7485fe6f11af29433bc51cab58009521f205840f5b4ae3a32fa7f92e8534fdf5"
QWEN3_URL = ("https://huggingface.co/Qwen/Qwen3-4B-GGUF/resolve/"
             "a9a60d009fa7ff9606305047c2bf77ac25dbec49/" + QWEN3_NAME)

def digest(path):
    checksum = sha256()
    with path.open("rb") as source:
        for chunk in iter(lambda: source.read(1 << 20), b""):
            checksum.update(chunk)
    return checksum.hexdigest()

def fetch(name, url, expected):
    path = CACHE / name
    if path.exists() and digest(path) == expected:
        return path
    tmp = path.with_suffix(".part")
    subprocess.run(["curl", "-fsSL", "--retry", "3", "--max-time", "600", url, "-o", tmp], check=True)
    if digest(tmp) != expected:
        raise RuntimeError("Download integrity check failed for " + name)
    tmp.replace(path)
    return path

def fetch_qwen3():
    # An independent file can stay installed across APK upgrades. Never
    # replace a usable model with a partial download or an HTML error page.
    target = CACHE / QWEN3_NAME
    def valid(path):
        return path.is_file() and path.stat().st_size == QWEN3_BYTES and digest(path) == QWEN3
    if valid(target):
        return target
    tmp = target.with_suffix(".gguf.part")
    local = Path.home() / "Downloads" / QWEN3_NAME
    if valid(local):
        shutil.copyfile(local, tmp)
    else:
        if tmp.exists() and tmp.stat().st_size >= QWEN3_BYTES:
            tmp.unlink()
        subprocess.run(["curl", "-fsSL", "--retry", "2", "--connect-timeout", "20",
                        "--max-time", "3600", "-C", "-", "-o", tmp, QWEN3_URL], check=True)
    if not valid(tmp):
        raise RuntimeError("Qwen3-4B download was incomplete or did not match the published SHA256")
    tmp.replace(target)
    return target

if __name__ == "__main__":
    if "--model-only" in sys.argv:
        print(fetch_qwen3())
        sys.exit(0)
    archive = fetch("llama-b6770.tgz", "https://codeload.github.com/ggml-org/llama.cpp/tar.gz/refs/tags/b6770", LLAMA)
    if not (CACHE / "llama.cpp-b6770" / "CMakeLists.txt").is_file():
        subprocess.run(["tar", "-xzf", archive, "-C", CACHE], check=True)
    if "--mac" not in sys.argv:
        fetch("vosk.zip", "https://alphacephei.com/vosk/models/vosk-model-small-en-us-0.15.zip", VOSK)
    # Coast reuses the private Qwen3 file on the phone. Only --model-only
    # prepares it for a separate transfer by the installer.
    if "--coast" not in sys.argv:
        fetch("qwen.gguf", "https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF/resolve/9217f5db79a29953eb74d5343926648285ec7e67/qwen2.5-0.5b-instruct-q4_k_m.gguf", QWEN)
