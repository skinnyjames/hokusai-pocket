---
layout: doc
---
# class Dynamic < Hokusai::Block <Badge type="info" text="public" />
Measures it's children and emits the width and height
### Props

* `computed :reverse, default: false
`
* `computed :vertical, default: true
`
* `computed :justify, default: nil, convert: proc(&:to_sym)
`
* `computed :align, default: nil, convert: proc(&:to_sym)
`
* `computed :gap, default: nil, convert: proc(&:to_f)
`



### Emits

* `emit("size_updated", width, height)`




