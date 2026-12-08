# Public: Measures it's children and emits the width and height
class Hokusai::Blocks::Dynamic < Hokusai::Block
  template <<~EOF
    [template]
      slot
  EOF

  computed :reverse, default: false
  computed :vertical, default: true
  computed :justify, default: nil, convert: proc(&:to_sym)
  computed :align, default: nil, convert: proc(&:to_sym)
  computed :gap, default: nil, convert: proc(&:to_f)

  def before_render(canvas)
    canvas.justify = justify if justify
    canvas.align = align if align
    canvas.gap = gap if gap
  end

  def before_updated
    width, height = compute_size

    emit("size_updated", width, height)
  end

  def on_resize(_)
    compute_size
  end

  def on_mounted
    compute_size
  end

  def compute_size
    h = 0.0
    w = 0.0

    if vertical
      children.each do |block|
        h += block.node.meta.get_prop?(:height)&.to_f || 0.0
        w += block.node.meta.get_prop?(:width)&.to_f || 0.0
      end
    else
      w += children.sum { |block| block.node.meta.get_prop?(:width)&.to_f || 0.0 }
      h = children.map {|block| block.node.meta.get_prop?(:height)&.to_f || 0.0 }.max
    end
    
    node.meta.set_prop(:height, h)

    [w, h]
  end

  def render(canvas)
    canvas.vertical = vertical
    canvas.reverse = (reverse == true || reverse == "true")
    
    
    yield canvas
  end
end