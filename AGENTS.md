# AGENT INSTRUCTIONS

you do not _have to_ (but still may), 
tell me when you are following the instructions
in this specfific file. 
just follow them.

## commented nuggets

I prefer narrow-er code than most.
try to keep code lines 60 col or less.

we should be quite liberal with comments,
and assume the reader is not already familiar with 
the project, or the language of any particular file

we should prefer comments for each block of code.
that is, we want the code to be in little 'nuggets' of
non-whitespace lines that does one thing.

each 'nugget', including comments, should try to stay 
below 24 lines

in files that use # comments, each nugget should start
with a numbered comment:

```text
# 1.
# this nugget does one thing
```

the numbers should increase in order through the file.

a shebang may be its own unnumbered first nugget.

prose and data files, like markdown and json, do not need
numbered nuggets.

in rich files, meaning source files that use # comments,
there must be at least one numbered nugget. a shebang does
not count as that nugget.

the first numbered nugget must be comment-only. it explains
what the whole file is for.

every later numbered nugget must include real code attached
to its comment.

if these rules make a comment too large for the nugget
limits, move the longer explanation into the nearest docs/
folder and link to it with @path/to/doc.md syntax.

be agressive about optimizing comments in a file.
keeping things up to date, not stale, 
focusing on a literate style, and balancing code choices
against 'i need to be able to document this as if it were
a tutorial'

each source file should start with a short comment that
explains what the file is for.

the opening comment should describe the file's role in the
project before explaining implementation details.

for formats that do not allow comments, like json, prefer a
nearby readme, docs page, or clearly named data fields.

nuggets/nuggets is meant to help with this

## misc

don't be afraid to edit README.md. we want it to always
be a good entry point to the project
