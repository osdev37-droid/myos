#include <stdlib.h>
#include <unistd.h>
/* start a program without blocking the taskbar */
void launch(const char *cmd) {
    if (fork() == 0) {
        setsid();
        execl("/bin/sh", "sh", "-c", cmd, (char *)NULL);
        _exit(127);
    }
}
