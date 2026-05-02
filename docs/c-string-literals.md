# C String Literals

This note explains the small C-style notation used in other
docs to describe final string values.

A C string literal is text inside double quotes:

```c
"hello"
```

That describes this five-character string:

```text
hello
```

Some characters are easier to write with backslash escapes.
The escape `\n` means one newline character:

```c
"hello\nworld"
```

That describes this two-line string:

```text
hello
world
```

C also joins adjacent string literals:

```c
"hello"
"world"
```

That describes the same string as:

```c
"helloworld"
```

In these docs, C string literals are just a notation. They
help describe what string value some other language creates.
