---
layout: doc
---
# class PaxHeader <Badge type="warning" text="internal" />
Implements the PAX Extended Header as a Ruby class. The header consists of following
format:

```
<decimal-length><space><ascii-keyword>=<value><newline>
```

Where:

- `decimal-length`: the total number of bytes for the PaxHeader record using ASCII
  decimal values; this includes the terminal newline (0x10).
- `space` is a single literal ASCII space (0x20).
- `ascii-keyword` is a PAX Extended Header keyword, which may be any ASCII character
  except newline (0x10) or equal sign (0x3D).
- `=` is the literal ASCII equal sign (0x3D).
- `value` is any series of bytes except newline (0x10).
- `newline` is the literal ASCII newline (0x10).

There are several keywords defined in the POSIX standard; some of them are supported in
this class, but may not be supported by Minitar as a whole.

Primary support for PAX extended headers is for extracting size information for large
file support. Other features may be added in the future.

