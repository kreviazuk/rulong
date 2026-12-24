#include <mach-o/dyld.h>
#include <libgen.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

int main(int argc, char **argv) {
    char executable[PATH_MAX];
    uint32_t size = sizeof(executable);
    if (_NSGetExecutablePath(executable, &size) ||
        chdir(dirname(executable)) || chdir("../Resources")) return 1;
    char **options = calloc(argc + 6, sizeof(char *));
    if (!options) return 1;
    options[0] = "../Helpers/Godot.app/Contents/MacOS/Godot";
    options[1] = "--main-pack";
    options[2] = "MapleBay.pck";
    options[3] = "--resolution";
    options[4] = "1200x600";
    for (int i = 1; i < argc; ++i) options[4+i] = argv[i];
    execv(options[0], options);
    perror("Maple Bay");
    return 1;
}
