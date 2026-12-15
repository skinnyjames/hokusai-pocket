---
layout: doc
---
# class Proxy <Badge type="warning" text="internal" />
A proxy class to refer to dependencies
#### Examples

```ruby
# dependency classes/constants are unrolled directly
Hokusai.deps.Sumi.Checkbox
# use + to unroll dependency modules
include +Hokusai.deps.Sumi.Animated
```


