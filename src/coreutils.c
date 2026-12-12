/* Copyright (C) 2014-2026 Free Software Foundation, Inc.

   This program is free software: you can redistribute it and/or modify
   it under the terms of the GNU General Public License as published by
   the Free Software Foundation, either version 3 of the License, or
   (at your option) any later version.

   This program is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
   GNU General Public License for more details.

   You should have received a copy of the GNU General Public License
   along with this program.  If not, see <https://www.gnu.org/licenses/>.  */

/* coreutils.c aggregates the functionality of every other tool into a single
   binary multiplexed by the value of argv[0]. This is enabled by passing
   --enable-single-binary to configure.

   Written by Alex Deymo <deymo@chromium.org>.  */

#include <config.h>
#include <getopt.h>
#include <stdio.h>
#if HAVE_PRCTL
# include <sys/prctl.h>
#endif

#include "system.h"
#include "quote.h"

#ifdef SINGLE_BINARY
/* Declare the main function on each one of the selected tools.  This name
   needs to match the one passed as CFLAGS on single-binary.mk (generated
   by gen-single-binary.sh). */
# define SINGLE_BINARY_PROGRAM(prog_name_str, main_name) \
  int single_binary_main_##main_name (int, char **);
# include "coreutils.h"
# undef SINGLE_BINARY_PROGRAM
#endif

/* The official name of this program (e.g., no 'g' prefix).  */
#define PROGRAM_NAME "coreutils"

#define AUTHORS \
  proper_name ("Alex Deymo")

enum { LIST_OPTION = CHAR_MAX + 1 };

static struct option const long_options[] =
{
  {"list", no_argument, NULL, LIST_OPTION},
  {GETOPT_HELP_OPTION_DECL},
  {GETOPT_VERSION_OPTION_DECL},
  {NULL, 0, NULL, 0}
};

/* Print the program names separated by SEP, wrapping at 80 columns for ' '.  */
static void
list_programs (char sep)
{
  static char const names[] =
#ifdef SINGLE_BINARY
# define SINGLE_BINARY_PROGRAM(prog_name_str, main_name) prog_name_str "\0"
# include "coreutils.h"
# undef SINGLE_BINARY_PROGRAM
#endif
    "";

  size_t width = 0;
  for (char const *p = names; *p; )
    {
      size_t len = strlen (p);
      if (sep == ' ' && 80 < width + 1 + len)
        {
          putchar ('\n');
          width = 0;
        }
      if (sep == ' ' || p != names)
        putchar (sep);
      fputs (p, stdout);
      width += len + 1;
      p += len + 1;
    }
  if (*names)
    putchar ('\n');
}

void
usage (int status)
{
  if (status != EXIT_SUCCESS)
    emit_try_help ();
  else
    {
      printf (_("\
Usage: %s PROGRAM_NAME [PARAMETERS]...\n\
  or:  %s OPTION\n"),
              program_name, program_name);
      fputs (_("\
Execute the PROGRAM_NAME built-in program with the given PARAMETERS.\n\
\n"), stdout);
      oputs (_("\
      --list\n\
         list supported programs, one per line\n\
"));
      oputs (HELP_OPTION_DESCRIPTION);
      oputs (VERSION_OPTION_DESCRIPTION);

#ifdef SINGLE_BINARY
      fputs ("\nSupported programs:\n", stdout);
      list_programs (' ');
#endif

      printf (_("\
\n\
Use: '%s PROGRAM_NAME --help' for individual program help.\n"),
              program_name);
      emit_ancillary_info (PROGRAM_NAME);
    }
  exit (status);
}

static void
launch_program (char const *prog_name, int prog_argc, char **prog_argv)
{
  int (*prog_main) (int, char **) = NULL;

  /* Ensure that at least one parameter was passed.  */
  if (!prog_argc || !prog_argv || !prog_argv[0] || !prog_name)
    return;

#ifdef SINGLE_BINARY
  /* Also accept the internal name for "install", as "ginstall"
     was the only accepted --coreutils-prog argument from v8.23 to v9.12.  */
  if (streq (prog_name, "ginstall"))
    prog_name = "install";

  if (false);
  /* Look up the right main program.  */
# define SINGLE_BINARY_PROGRAM(prog_name_str, main_name) \
  else if (streq (prog_name_str, prog_name)) \
    prog_main = single_binary_main_##main_name;
# include "coreutils.h"
# undef SINGLE_BINARY_PROGRAM
#endif

  if (! prog_main)
    return;

#if HAVE_PRCTL && defined PR_SET_NAME
  /* Not being able to set the program name is not a fatal error.  */
  prctl (PR_SET_NAME, last_component (prog_argv[0]));
#endif
#if HAVE_PRCTL && defined PR_SET_MM_ARG_START
  /* Shift the beginning of the command line to prog_argv[0] (if set) so
     /proc/$pid/cmdline reflects a more specific value.  Note one needs
     CAP_SYS_RESOURCE or root privileges for this to succeed.  */
  prctl (PR_SET_MM, PR_SET_MM_ARG_START, prog_argv[0], 0, 0);
#endif

  exit (prog_main (prog_argc, prog_argv));
}

int
main (int argc, char **argv)
{
  /* A login shell can have '-' prepended to argv[0].  */
  char const *invocation = argv[0];
  if (*invocation == '-')
    invocation++;
  char *prog_name = last_component (invocation);
  int optc;

  /* A built-in selected by argv[0] takes precedence over argv[1].  */
  launch_program (prog_name, argc, argv);

  /* Only the dispatcher may select a built-in from its arguments.  */
  bool is_coreutils = (str_endswith (prog_name, PROGRAM_NAME)
                       || (EXEEXT[0]
                           && str_endswith (prog_name, PROGRAM_NAME EXEEXT)));
  size_t nskip = 0;
  if (is_coreutils && argc >= 2)
    {
      char *arg_name = NULL;

      /* --coreutils-prog is deprecated since v9.13.  */
      if (STRPREFIX (argv[1], "--coreutils-prog="))
        {
          nskip = 1;
          arg_name = prog_name = argv[1] + strlen ("--coreutils-prog=");
        }
      else if (STRPREFIX (argv[1], "--coreutils-prog-shebang="))
        {
          prog_name = argv[1] + strlen ("--coreutils-prog-shebang=");
          if (argc >= 3)
            {
              nskip = 2;
              arg_name = last_component (argv[2]);
            }
          else
            {
              /* There is no script operand to replace, so skip only the
                 option itself.  Skipping two would assign to argv[argc],
                 overwriting the null pointer that terminates argv, and
                 would leave the built-in with no arguments at all.  */
              nskip = 1;
              arg_name = prog_name;
            }
        }
      else if (argv[1][0] != '-')
        {
          nskip = 1;
          arg_name = prog_name = argv[1];
        }

      if (nskip)
        {
          argv[nskip] = arg_name; /* XXX: Discards any specified path.  */
          launch_program (prog_name, argc - nskip, argv + nskip);
        }
    }

  /* Only process options if calling multi-call binary directly,
     otherwise `foo --version` would succeed.  */
  if (nskip || !is_coreutils)
    {
      fprintf (stderr, _("%s: unknown program %s\n"),
               PROGRAM_NAME, quote (prog_name));
      exit (EXIT_FAILURE);
    }

  /* From here on, we behave like any other coreutils program.  */
  initialize_main (&argc, &argv);
  set_program_name (argv[0]);
  setlocale (LC_ALL, "");
  bindtextdomain (PACKAGE, LOCALEDIR);
  textdomain (PACKAGE);
  atexit (close_stdout);

  bool list = false;
  while ((optc = getopt_long (argc, argv, "", long_options, NULL)) != -1)
    switch (optc)
      {
      case LIST_OPTION:
        list = true;
        break;

      case_GETOPT_HELP_CHAR;

      case_GETOPT_VERSION_CHAR (PROGRAM_NAME, AUTHORS);

      default:
        usage (EXIT_FAILURE);
      }

  if (list)
    {
      list_programs ('\n');
      return EXIT_SUCCESS;
    }

  usage (EXIT_FAILURE);
}
