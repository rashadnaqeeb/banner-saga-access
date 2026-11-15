/*
 * Speech helper for Banner Saga Access.
 *
 * The game runs on Adobe AIR, which can't call a native library, but it can
 * start a process and write to its standard input. The mod starts this helper
 * and sends it one command per line, UTF-8:
 *
 *   S<text>   speak, interrupting whatever is being spoken
 *   Q<text>   speak after whatever is being spoken
 *   X         stop speaking
 *
 * Speech goes through Prism, so it reaches the running screen reader (and its
 * braille display) or falls back to the system voice. The helper exits when
 * its standard input closes, which happens when the game exits.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "prism.h"

#ifdef _WIN32
#include <fcntl.h>
#include <io.h>
#endif

#define MAX_LINE 65536

static void log_line(const char *msg, const char *detail) {
  fprintf(stdout, "%s%s%s\n", msg, detail ? " " : "", detail ? detail : "");
  fflush(stdout);
}

int main(void) {
#ifdef _WIN32
  _setmode(_fileno(stdin), _O_BINARY);
#endif
  PrismConfig cfg = prism_config_init();
  PrismContext *ctx = prism_init(&cfg);
  if (!ctx) {
    log_line("error prism_init failed", NULL);
    return 1;
  }
  PrismBackend *backend = prism_registry_acquire_best(ctx);
  if (!backend) {
    log_line("error no speech backend", NULL);
    prism_shutdown(ctx);
    return 1;
  }
  (void)prism_backend_initialize(backend);
  log_line("ready", prism_backend_name(backend));

  static char line[MAX_LINE];
  while (fgets(line, sizeof line, stdin)) {
    size_t n = strlen(line);
    while (n && (line[n - 1] == '\n' || line[n - 1] == '\r'))
      line[--n] = '\0';
    if (!n)
      continue;
    PrismError err = PRISM_OK;
    switch (line[0]) {
    case 'S':
      err = prism_backend_output(backend, line + 1, true);
      break;
    case 'Q':
      err = prism_backend_output(backend, line + 1, false);
      break;
    case 'X':
      err = prism_backend_stop(backend);
      break;
    default:
      log_line("error unknown command", line);
      continue;
    }
    if (err != PRISM_OK) {
      char code[16];
      snprintf(code, sizeof code, "%d", (int)err);
      log_line("error prism", code);
    }
  }
  prism_shutdown(ctx);
  return 0;
}
