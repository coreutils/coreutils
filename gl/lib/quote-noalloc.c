/* Quote file names for diagnostics without allocating memory.

   Copyright (C) 2027 Free Software Foundation, Inc.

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

#include "quote-noalloc.h"

#include <string.h>

char const *
quotearg_style_noalloc (enum quoting_style style, char const *arg)
{
  static char buf[4096];

  /* Temporarily change the defaults since clone_quoting_options allocates.  */
  enum quoting_style old_style = get_quoting_style (NULL);
  int old_flags = set_quoting_flags (NULL, QA_ELIDE_NULL_BYTES);
  int old_colon = set_char_quoting (NULL, ':',
                                    style == shell_escape_quoting_style);
  set_quoting_style (NULL, style);
  size_t len = quotearg_buffer (buf, sizeof buf, arg, -1, NULL);
  set_quoting_style (NULL, old_style);
  set_char_quoting (NULL, ':', old_colon);
  set_quoting_flags (NULL, old_flags);

  if (sizeof buf <= len)
    strcpy (buf + sizeof buf - sizeof "...", "...");
  return buf;
}
