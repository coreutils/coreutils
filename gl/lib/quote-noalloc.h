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

#ifndef QUOTE_NOALLOC_H
# define QUOTE_NOALLOC_H 1

# include "quotearg.h"

# ifdef __cplusplus
extern "C" {
# endif

/* Quote ARG in STYLE without calling xalloc_die, even in an exit handler.
   Each call overwrites the same 4096-byte buffer.  If the result would
   overflow it, truncate the result and end it with "...".  Use only when
   no other thread is quoting.  */
extern char const *quotearg_style_noalloc (enum quoting_style style,
                                           char const *arg)
  _GL_ATTRIBUTE_NONNULL ();

# ifdef __cplusplus
}
# endif

/* Quote only when necessary, including when ARG contains a colon.  */
# define quotef_noalloc(arg) \
  quotearg_style_noalloc (shell_escape_quoting_style, arg)

/* Always quote ARG, e.g., when surrounded by spaces.  */
# define quoteaf_noalloc(arg) \
  quotearg_style_noalloc (shell_escape_always_quoting_style, arg)

#endif
