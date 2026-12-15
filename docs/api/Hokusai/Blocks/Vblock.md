---
layout: doc
---
# class Vblock < Hokusai::Block <Badge type="info" text="public" />
Renders all children vertically
### Props

* `computed :padding, default: [0, 0, 0, 0], convert: Hokusai::Padding
`
* `computed :background, default: nil, convert: Hokusai::Color
`
* `computed :rounding, default: 0.0
`
* `computed :outline, default: Hokusai::Outline.default, convert: Hokusai::Outline
`
* `computed :outline_color, default: nil, convert: Hokusai::Color
`
* `computed :reverse, default: false
`
* `computed :justify, default: nil, convert: proc(&:to_sym)
`
* `computed :align, default: nil, convert: proc(&:to_sym)
`
* `computed :gap, default: nil, convert: proc(&:to_f)
`




