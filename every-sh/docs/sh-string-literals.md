# Sh String Literals

This note explains one small part of reading shell scripts:
how quoted pieces become a single string.

It uses the C-style notation from
`@docs/c-string-literals.md` to describe final strings.

## Single Quotes

Single quotes keep text literal.

```sh
'hello $name'
```

That describes this final string:

```c
"hello $name"
```

The `$name` part is just text. The shell does not treat it
as a variable while it is inside single quotes.

## Double Quotes

Double quotes still let variables expand.

```sh
"hello $name"
```

If `name` contains `Ada`, that describes this final string:

```c
"hello Ada"
```

Double quotes are still important because they keep the
expanded value together as one shell word.

## Adjacent Pieces

Shell joins adjacent quoted pieces into one word. No extra
spaces are added.

```sh
'hello '"$name"'!'
```

If `name` contains `Ada`, that describes this final string:

```c
"hello Ada!"
```

The single-quoted pieces provide literal text. The
double-quoted piece expands the variable.

## Multiline Strings

A quoted shell string can span more than one source line.
The newline characters become part of the value.

```sh
'
hello
'
```

That describes this final string:

```c
"\nhello\n"
```

The first newline appears right after the opening quote. The
last newline appears right before the closing quote.
