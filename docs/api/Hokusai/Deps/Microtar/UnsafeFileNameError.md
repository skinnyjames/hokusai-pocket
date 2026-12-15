---
layout: doc
---
# class UnsafeFileNameError < Error 
The exception raised when an entry name cannot be safely written on the current
platform (for example, a name containing `:` on Windows, which may address an NTFS
alternate data stream).

