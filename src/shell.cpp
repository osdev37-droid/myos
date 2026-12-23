#include <X11/Xlib.h>
#include <X11/Xatom.h>
#include <Imlib2.h>
#include <sys/select.h>
#include <csignal>
#include <cstring>
#include <ctime>
#include <string>

extern "C" void cpu_vendor(char out[13]);
extern "C" void launch(const char *cmd);

struct Button { const char *label, *cmd; };
static const Button buttons[] = {
    {"Microsoft Edge", "microsoft-edge-stable"},
    {"Files",          "pcmanfm"},
    {"Notepad (Win)",  "wine notepad"},
    {"Explorer (Win)", "wine explorer"},
    {"Terminal",       "xterm"},
    {"Power off",      "systemctl poweroff"},
};
const int N = sizeof(buttons) / sizeof(buttons[0]), W = 130, H = 40;

#define TEX "/usr/share/myos/textures/"

/* draw a PNG stretched to the box; false if the file is missing */
static bool texture(Drawable to, const char *path, int x, int y, int w, int h) {
    Imlib_Image img = imlib_load_image(path);
    if (!img) return false;
    imlib_context_set_image(img);
    imlib_context_set_drawable(to);
    imlib_render_image_on_drawable_at_size(x, y, w, h);
    imlib_free_image();
    return true;
}

int main() {
    signal(SIGCHLD, SIG_IGN);
    Display *d = XOpenDisplay(nullptr);
    if (!d) return 1;
    int s = DefaultScreen(d), sw = DisplayWidth(d, s), sh = DisplayHeight(d, s);
    Window w = XCreateSimpleWindow(d, RootWindow(d, s), 0, sh - H, sw, H, 0, 0, 0x1f2430);

    Atom type = XInternAtom(d, "_NET_WM_WINDOW_TYPE", False);
    Atom dock = XInternAtom(d, "_NET_WM_WINDOW_TYPE_DOCK", False);
    XChangeProperty(d, w, type, XA_ATOM, 32, PropModeReplace, (unsigned char *)&dock, 1);
    long strut[4] = {0, 0, 0, H};  /* keep maximized windows above the bar */
    XChangeProperty(d, w, XInternAtom(d, "_NET_WM_STRUT", False), XA_CARDINAL, 32,
                    PropModeReplace, (unsigned char *)strut, 4);

    imlib_context_set_display(d);
    imlib_context_set_visual(DefaultVisual(d, s));
    imlib_context_set_colormap(DefaultColormap(d, s));

    XSelectInput(d, w, ExposureMask | ButtonPressMask);
    XMapWindow(d, w);
    GC gc = XCreateGC(d, w, 0, nullptr);
    char cpu[13];
    cpu_vendor(cpu);

    auto draw = [&] {
        XClearWindow(d, w);
        for (int x = 0; x < sw; x += H) texture(w, TEX "bar.png", x, 0, H, H);
        for (int i = 0; i < N; i++) {
            XSetForeground(d, gc, 0x3a4258);
            if (!texture(w, TEX "button.png", i * W + 4, 4, W - 8, H - 8))
                XFillRectangle(d, w, gc, i * W + 4, 4, W - 8, H - 8);
            XSetForeground(d, gc, 0xffffff);
            XDrawString(d, w, gc, i * W + 14, 25, buttons[i].label, strlen(buttons[i].label));
        }
        char t[16];
        time_t now = time(nullptr);
        strftime(t, sizeof t, "%H:%M", localtime(&now));
        std::string info = std::string(cpu) + "  " + t;
        XDrawString(d, w, gc, sw - 150, 25, info.c_str(), info.size());
    };

    for (;;) {
        while (XPending(d)) {
            XEvent e;
            XNextEvent(d, &e);
            if (e.type == Expose) draw();
            if (e.type == ButtonPress && e.xbutton.x / W < N) launch(buttons[e.xbutton.x / W].cmd);
        }
        fd_set fds;
        FD_ZERO(&fds);
        FD_SET(ConnectionNumber(d), &fds);
        timeval tv{10, 0};
        if (select(ConnectionNumber(d) + 1, &fds, nullptr, nullptr, &tv) == 0) draw();
    }
}
