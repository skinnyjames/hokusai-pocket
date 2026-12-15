
module Hokusai
  # Internal: Describes a Block with layout coordinates for rendering
  class PainterEntry
    attr_reader :block, :parent, :x, :y, :w, :h
    def initialize(block, x, y, w, h)
      @block = block
      @x = x
      @y = y
      @w = w
      @h = h
    end
  end

  class CursorState
    attr_accessor :set

    def initialize
      @set = false
    end
  end

  ZTARGET_ROOT = "root"
  ZTARGET_PARENT = "parent"

  # Internal: Responsible for iterating through the render tree, event handling, and invoking the draw callbacks
  #           Used by the C/MRuby backend
  class Painter
    attr_reader :root, :input, :before_render, :after_render,
                :events, :driver

    def initialize(root, input, automation_driver = nil)
      state = CursorState.new

      @driver = automation_driver
      @root = root
      @input = input
      @events = {
        hover: HoverEvent.new(input, state),
        wheel: WheelEvent.new(input, state),
        click: ClickEvent.new(input, state),
        mousemove: MouseMoveEvent.new(input, state),
        mouseout: MouseOutEvent.new(input, state),
        mouseup: MouseUpEvent.new(input, state),
        mousedown: MouseDownEvent.new(input, state),
        keyup: KeyUpEvent.new(input, state),
        keypress: KeyPressEvent.new(input, state),
        keydown: KeyDownEvent.new(input, state),
      }

      add_touch_events(events, input, state) unless input.touch.nil?

      if automation_driver
        on_before_render do |blocks, canvas, input|
          automation_driver.process(blocks, canvas, input)
        end
      end
    end

    def add_touch_events(events, input, state)
      events.merge!({
        tap: TapEvent.new(input, state),
        drag: DragEvent.new(input, state),
        doubletap: DoubletapEvent.new(input, state),
        taphold: TapHoldEvent.new(input, state),
        pinchin: PinchInEvent.new(input, state),
        pinchout: PinchOutEvent.new(input, state),
        swipe: SwipeEvent.new(input, state),
        taprelease: TapReleaseEvent.new(input, state),
        tapdown: TapDownEvent.new(input, state),
        tapup: TapUpEvent.new(input, state),
      })
    end

    def on_before_render(&block)
      @before_render = block
    end

    def on_after_render(&block)
      @after_render = block
    end

    # Internal: Render the block on this painter in (canvas)
    # 
    # canvas - a Hokusai::Canvas to render on
    # resize - boolean telling us if this frame is resized
    # capture: - kwarg telling us if we should capture events
    # 
    # Returns nothing
    def render(canvas, resize = false, capture: true)
      return if root.children.empty?

      zindexed = {}
      zindex_counter = 0

      zroot_x = canvas.x
      zroot_y = canvas.y
      zroot_w = canvas.width
      zroot_h = canvas.height

      @root.on_resize(canvas) if resize

      before_render&.call([root, nil], canvas, input)

      groups = []
      root_entry = PainterEntry.new(root, canvas.x, canvas.y, canvas.width, canvas.height)
      groups << [root_entry, measure([root], canvas)]

      unless input.touch
        mouse_y = input.mouse.pos.y
        can_capture = mouse_y >= (canvas.y || 0.0) && mouse_y <= (canvas.y || 0.0) + canvas.height
      else
        can_capture = true
      end

      hovered = false
      while payload = groups.pop
        group_parent, group_children = payload
        
        parent_z = group_parent.block.node.meta.get_prop(:z)&.to_i
        zindex_counter -= 1 if (parent_z || 0) > 0 && group_children.empty?

        while group = group_children.shift
          z = group.block.node.meta.get_prop(:z)&.to_i || 0
          ztarget = group.block.node.meta.get_prop(:ztarget)

          if (zindex_counter > 0 || z > 0)
            pos = group.block.node.meta.get_prop(:zposition)
            pos = pos.nil? ? Hokusai::Boundary.default : Hokusai::Boundary.convert(pos)

            case ztarget
            when ZTARGET_ROOT
              entry = PainterEntry.new(group.block, (zroot_x || 0.0) + pos.left, (zroot_y || 0.0) + pos.top, zroot_w + pos.right, zroot_h + pos.bottom).freeze
            when ZTARGET_PARENT
              entry = PainterEntry.new(group.block, (group_parent.x || 0.0) + pos.left, (group_parent.y || 0.0) + pos.top, group_parent.w + pos.right, group_parent.h + pos.bottom).freeze
            else
              entry = PainterEntry.new(group.block, group.x + pos.left, group.y + pos.top, group.w + pos.right, group.h + pos.bottom).freeze
            end
          else
            entry = PainterEntry.new(group.block, group.x, group.y, group.w, group.h).freeze
          end

          canvas.reset(entry.x, entry.y, entry.w, entry.h)
          group.block.before_render(canvas)

          before_render&.call([group.block, group.parent], canvas, input)

          if capture && !input.touch && input.hovered?(canvas)
            if target = group.block.node.meta.target
              group.block.node.add_evented_styles(target.class, "hover")
            end
          end

          if resize
            group.block.on_resize(canvas)
          end

          breaked = false

          group.block.render(canvas) do |local_canvas|
            # defer capture for zindexed items so they can stop propagation.
            if capture && (zindex_counter.zero? && z.zero?)
              capture_events(group.block, local_canvas, z: 0, hovered: hovered)
              # since evented styles happens during capture and z-index skips capture, well add some
            end

            local_children = (local_canvas.reverse? ? group.block.children?&.reverse : group.block.children?)

            unless local_children.nil?
              groups << [group_parent, group_children]
              parent = PainterEntry.new(group.block, canvas.x, canvas.y, canvas.width, canvas.height)
              wrap = group.block.node.meta.get_prop(:wrap) || false

              groups << [parent, measure(local_children, local_canvas, wrap: wrap)]

              breaked = true
            else
              breaked = false
            end
          end
          
          if z > 0
            zindex_counter += 1
            # puts ["start (#{z}) <#{parent_z}> {#{zindex_counter}} #{group.block.class}".colorize(:blue), z, group.block.node.portal&.ast&.id]
            zindexed[zindex_counter] ||= []
            zindexed[zindex_counter] << group
          elsif zindex_counter > 0
            zindexed[zindex_counter] ||= []
            # puts ["push (#{z}) <#{parent_z}>  {#{zindex_counter}} initial #{group.block.class}".colorize(:red), z, group.block.node.portal&.ast&.id]
            zindexed[zindex_counter] << group
          else
            # puts ["draw (#{z}) <#{parent_z}>  {#{zindex_counter}} #{group.block.class}".colorize(:yellow), z, group.block.node.portal&.ast&.id]
            group.block.execute_draw
          end

          break if breaked
        end
      end

      zindexed.sort.each do |z, groups|
        groups.each do |group|
          canvas.reset(group.x, group.y, group.w, group.h)
          capture_events(group.block, canvas, z: z || zindex_counter)

          group.block.execute_draw
        end
      end

      if capture
        events[:hover].bubble
        events[:wheel].bubble
        events[:click].bubble
        events[:keyup].bubble
        events[:keypress].bubble
        events[:mousemove].bubble
        events[:mouseout].bubble
        events[:mousedown].bubble
        events[:mouseup].bubble
        events[:keydown].bubble

        unless input.touch.nil?
          events[:tap].bubble
          events[:doubletap].bubble
          events[:drag].bubble
          events[:taphold].bubble
          events[:pinchin].bubble
          events[:pinchout].bubble
          events[:swipe].bubble
          events[:taprelease].bubble
          events[:tapdown].bubble
          events[:tapup].bubble
        end
      end

      after_render&.call
    end

    def resolve_percent(value, total)
      return nil if value.nil?
      str = value.to_s
      if str.end_with?("%")
        (str[0...-1].to_f / 100.0 * total).round.to_f
      else
        str.to_f
      end
    end

    def measure(children, canvas, wrap: false)
      return measure_wrap(children, canvas) if wrap

      x0 = canvas.x || 0.0
      y0 = canvas.y || 0.0
      vertical = canvas.vertical
      main  = vertical ? canvas.height : canvas.width
      cross = vertical ? canvas.width : canvas.height
      gap   = canvas.gap || 0.0

      specs = children.map do |block|
        block.before_layout(canvas)
        meta = block.node.meta
        z = meta.get_prop?(:z)&.to_i || 0
        w = resolve_percent(meta.get_prop?(:width), canvas.width)
        h = resolve_percent(meta.get_prop?(:height), canvas.height)
        vertical ? [block, z > 0, h, w] : [block, z > 0, w, h]
      end

      flow  = specs.reject { |s| s[1] }
      flex  = flow.count { |s| s[2].nil? }
      fixed = flow.inject(0.0) { |acc, s| acc + (s[2] || 0.0) }
      free  = main - fixed - gap * [flow.size - 1, 0].max

      flex_size = 0.0
      remainder = 0.0
      last_flex = nil

      if flex > 0
        flex_size = (free / flex).floor.to_f
        remainder = free - flex_size * flex
        last_flex = flow.reverse.find { |s| s[2].nil? }&.first
        free = 0.0
      end

      pos, between = case canvas.justify
        when :center  then [free / 2, 0.0]
        when :end     then [free, 0.0]
        when :between then [0.0, flow.size > 1 ? free / (flow.size - 1) : 0.0]
        else [0.0, 0.0]
      end

      specs.map do |block, out_of_flow, m, c|
        m ||= flex_size + (block.equal?(last_flex) ? remainder : 0.0)
        c ||= cross

        cpos = case canvas.align
          when :center then (cross - c) / 2
          when :end    then cross - c
          else 0.0
        end

        mp = pos.round.to_f
        cp = cpos.round.to_f

        entry = vertical ? PainterEntry.new(block, x0 + cp, y0 + mp, c, m)
                        : PainterEntry.new(block, x0 + mp, y0 + cp, m, c)

        pos += m + gap + between unless out_of_flow
        entry.freeze
      end
    end

    def measure_wrap(children, canvas)
      x0 = canvas.x || 0.0
      y0 = canvas.y || 0.0
      width = canvas.width
      height = canvas.height
      vertical = canvas.vertical

      count = 0
      wcount = 0
      hcount = 0
      wsum = 0.0
      hsum = 0.0

      sizes = children.map do |block|
        block.before_layout(canvas)
        meta = block.node.meta
        z = meta.get_prop?(:z)&.to_i || 0
        w = resolve_percent(meta.get_prop?(:width), width)
        h = resolve_percent(meta.get_prop?(:height), height)

        unless z > 0
          if w
            wsum += w
            wcount += 1
          end

          if h
            hsum += h
            hcount += 1
          end

          count += 1
        end

        [w, h]
      end

      neww = width
      newh = height

      if vertical
        c = count - hcount
        newh = (height - hsum) / (c.zero? ? 1 : c)
      else
        c = count - wcount
        neww = (width - wsum) / (c.zero? ? 1 : c)
      end

      x = x0
      y = y0

      children.each_with_index.map do |block, i|
        w = sizes[i][0] || neww
        h = sizes[i][1] || newh

        if !vertical && x > x0 && x + w > x0 + width
          y += h
          x = x0
        end

        entry = PainterEntry.new(block, x, y, w, h).freeze

        if vertical
          y += h
        else
          x += w
        end

        entry
      end
    end

    def capture_events(block, canvas, z: 0, hovered: false)
      if block.node.portal.nil?
        return
      end

      @focused ||= []
      
      events[:keydown].capture(block, canvas)

      # handle focusing
      if input.hovered?(canvas) && input.mouse.left.clicked
        block.node.meta.focus
        if z > 0
          # reblur anything underneath this block.
          @focused.reject! do |fz, fblock, fcanvas|
            if fz < z && input.hovered?(fcanvas)
              fblock.node.meta.blur
              true
            end
          end
        end

        @focused << [z, block, canvas.dup]
      elsif input.mouse.left.clicked
        block.node.meta.blur
      end

      if !input.touch
        if input.hovered?(canvas)
          events[:hover].capture(block, canvas)
          events[:click].capture(block, canvas)
          events[:wheel].capture(block, canvas)
          events[:mouseup].capture(block, canvas)
          events[:mousedown].capture(block, canvas)
        else
          events[:mouseout].capture(block, canvas)
        end
        events[:mousemove].capture(block, canvas)
    
        if input.hovered?(canvas) || block.node.meta.focused || input.keyboard_override
          events[:keyup].capture(block, canvas)
          events[:keypress].capture(block, canvas)
        end
      end

      unless input.touch.nil?
        events[:click].capture(block, canvas)
        events[:keyup].capture(block, canvas)
        events[:keypress].capture(block, canvas)
        events[:doubletap].capture(block, canvas)
        events[:tap].capture(block, canvas)
        events[:tapdown].capture(block, canvas)
        events[:taprelease].capture(block, canvas)
        events[:tapup].capture(block, canvas)
        events[:drag].capture(block, canvas)
        events[:taphold].capture(block, canvas)
        events[:pinchin].capture(block, canvas)
        events[:pinchout].capture(block, canvas)
        events[:swipe].capture(block, canvas)
      end
    end
  end
end
