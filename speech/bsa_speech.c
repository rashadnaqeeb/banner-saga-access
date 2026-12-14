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
#else
#include <glob.h>
#endif

#define MAX_LINE 65536

static void log_line(const char *msg, const char *detail) {
  fprintf(stdout, "%s%s%s\n", msg, detail ? " " : "", detail ? detail : "");
  fflush(stdout);
}

#ifdef __APPLE__
/*
 * Prism only knows VoiceOver and the system voice on macOS. Other screen
 * readers provide their own backend as a Prism plugin, which they install at
 * ~/Library/Application Support/<app>/prism/lib<Name>PrismPlugin.dylib.
 * Returns a registry holding Prism's own backends plus every plugin found
 * there (each ranks itself), or NULL for Prism's default registry.
 */
static PrismRegistry *registry_with_plugins(void) {
  const char *home = getenv("HOME");
  if (!home)
    return NULL;
  char pattern[1024];
  snprintf(pattern, sizeof pattern,
           "%s/Library/Application Support/*/prism/lib*PrismPlugin.dylib",
           home);
  glob_t found;
  if (glob(pattern, 0, NULL, &found) != 0)
    return NULL;
  PrismRegistry *registry = NULL;
  PrismRegistryBuilder *builder = prism_registry_builder_new();
  if (builder) {
    size_t loaded = 0;
    for (size_t i = 0; i < found.gl_pathc; i++) {
      size_t count = 0;
      if (prism_registry_builder_add_library(builder, found.gl_pathv[i], -1,
                                             &count) == PRISM_OK) {
        log_line("plugin", found.gl_pathv[i]);
        loaded += count;
      } else {
        log_line("error plugin failed to load", found.gl_pathv[i]);
      }
    }
    if (loaded)
      registry = prism_registry_freeze(builder);
    prism_registry_builder_free(builder);
  }
  globfree(&found);
  return registry;
}
#endif

int main(void) {
#ifdef _WIN32
  _setmode(_fileno(stdin), _O_BINARY);
#endif
  PrismConfig cfg = prism_config_init();
#ifdef __APPLE__
  cfg.registry = registry_with_plugins();
#endif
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
  // The best backend usually comes initialized already.
  PrismError init = prism_backend_initialize(backend);
  if (init != PRISM_OK && init != PRISM_ERROR_ALREADY_INITIALIZED) {
    char code[16];
    snprintf(code, sizeof code, "%d", (int)init);
    log_line("error prism initialize", code);
  }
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
