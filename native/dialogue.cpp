// Both builds run the same local, bounded ChatML turn. The text can only be
// displayed by the caller. It does not execute transactions or modify a save.
#include <llama.h>
#include <algorithm>
#include <atomic>
#include <cstdio>
#include <fstream>
#include <iostream>
#include <memory>
#include <string>
#include <vector>
#include <mutex>

static std::mutex mutex_;
static std::atomic<bool> interrupted(false);
static llama_model * model = nullptr;
static void quiet_log(ggml_log_level, const char *, void *) {}
static bool cancelled(void *) { return interrupted.load(); }
static std::string run(const std::string & path, const std::string & prompt) {
    std::lock_guard<std::mutex> guard(mutex_);
    interrupted = false;
    if (!model) {
        llama_log_set(quiet_log, nullptr);
        llama_backend_init();
        llama_model_params params = llama_model_default_params();
        params.n_gpu_layers = 0;
        model = llama_model_load_from_file(path.c_str(), params);
        if (!model) return {};
    }
    auto vocab = llama_model_get_vocab(model);
    std::vector<llama_token> input(688);
    int n = llama_tokenize(vocab, prompt.data(), (int)prompt.size(), input.data(), (int)input.size(), false, true);
    if (n <= 0 || interrupted) return {};
    auto cfg = llama_context_default_params();
    cfg.n_ctx = 768;
    cfg.n_batch = 768;
    cfg.n_ubatch = 128;
    cfg.n_threads = 4;
    cfg.n_threads_batch = 4;
    cfg.abort_callback = cancelled;
    std::unique_ptr<llama_context, decltype(&llama_free)> ctx(llama_init_from_model(model, cfg), llama_free);
    if (!ctx) return {};
    std::unique_ptr<llama_sampler, decltype(&llama_sampler_free)> sampler(
        llama_sampler_chain_init(llama_sampler_chain_default_params()), llama_sampler_free);
    llama_sampler_chain_add(sampler.get(), llama_sampler_init_penalties(48, 1.08f, 0.f, 0.f));
    llama_sampler_chain_add(sampler.get(), llama_sampler_init_greedy());
    std::string response;
    auto batch = llama_batch_get_one(input.data(), n);
    llama_token token{};
    for (int i=0; i<48 && !interrupted; ++i) {
        if (llama_decode(ctx.get(), batch) != 0) return {};
        token = llama_sampler_sample(sampler.get(), ctx.get(), -1);
        if (llama_vocab_is_eog(vocab, token)) break;
        char part[256];
        int len = llama_token_to_piece(vocab, token, part, sizeof(part), 0, false);
        if (len < 0) return {};
        response.append(part, len);
        if (response.find('\n') != std::string::npos) break;
        if (response.size()>72 && response.find_last_of("!?." ) == response.size()-1) break;
        batch = llama_batch_get_one(&token, 1);
    }
    return interrupted ? std::string{} : response;
}
#ifdef __ANDROID__
#include <jni.h>
static std::string read_string(JNIEnv *env, jstring value) {
    const char * text=env->GetStringUTFChars(value,nullptr);
    if (!text) return {};
    std::string result(text);
    env->ReleaseStringUTFChars(value,text);
    return result;
}
extern "C" JNIEXPORT jbyteArray JNICALL Java_com_godot_game_MapleVoice_generate(JNIEnv *env, jclass, jstring file, jstring text) {
    std::string result = run(read_string(env,file), read_string(env,text));
    jbyteArray bytes=env->NewByteArray((int)result.size());
    if(bytes) env->SetByteArrayRegion(bytes, 0, result.size(), reinterpret_cast<const jbyte *>(result.data()));
    return bytes;
}
extern "C" JNIEXPORT void JNICALL Java_com_godot_game_MapleVoice_interrupt(JNIEnv *, jclass) {
    interrupted=true;
}
#else
int main(int argc, char **argv) {
    if (argc!=2) return 2;
    std::string prompt;
    std::getline(std::cin,prompt,'\x1e');
    auto reply=run(argv[1],prompt);
    std::cout<<reply<<std::endl;
    if(model)llama_model_free(model);
    llama_backend_free();
    return reply.empty() ? 1 : 0;
}
#endif
