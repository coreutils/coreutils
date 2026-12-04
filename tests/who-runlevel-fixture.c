/* Copyright (C) 2026 Free Software Foundation, Inc.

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

#include <config.h>

#include <stdio.h>
#include <string.h>
#include <sys/stat.h>

#include "readutmp.h"

int
main (int argc, char **argv)
{
#if HAVE_UTMPX_H && defined RUN_LVL && HAVE_STRUCT_UTMPX_UT_PID
  if (argc != 4 || strlen (argv[2]) != 1 || strlen (argv[3]) != 1)
    return 1;

  struct UTMP_STRUCT_NAME entry = { 0 };
  entry.ut_type = RUN_LVL;
  snprintf (entry.ut_line, sizeof entry.ut_line, "run-level %c", argv[2][0]);
# if defined __sun
  entry.ut_pid = 1;
  entry.ut_exit.e_termination = argv[2][0];
  entry.ut_exit.e_exit = argv[3][0];
# else
  entry.ut_pid = argv[3][0] * 256 + argv[2][0];
# endif

  FILE *file = fopen (argv[1], "wb");
  if (!file)
    return 1;
# if defined __sun
  /* Solaris converts API records to a distinct on-disk representation.  */
  if (fclose (file) != 0)
    return 1;
  updwtmpx (argv[1], &entry);
  struct stat st;
  return stat (argv[1], &st) != 0 || st.st_size == 0;
# else
  return fwrite (&entry, sizeof entry, 1, file) != 1 || fclose (file) != 0;
# endif
#else
  return 77;
#endif
}
