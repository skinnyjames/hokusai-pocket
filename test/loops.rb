class LoopsTest < Hokusai::Test
  let(:destroyed) { [] }

  let(:row) do
    log = destroyed

    Class.new(Hokusai::Block) do
      template <<~EOF
      [template]
        virtual
      EOF

      computed :id, default: nil
      computed :title, default: nil

      define_method(:before_destroy) { log << id }
    end
  end

  let(:box) do
    Class.new(Hokusai::Block) do
      template <<~EOF
      [template]
        slot
      EOF

      computed :label, default: nil
    end
  end

  def mount_list(start = [])
    row_klass = row
    box_klass = box

    klass = Class.new(Hokusai::Block) do
      template do
        child(box_klass) do
          prop(:label) { label }

          each_child(row_klass, :items) do |item|
            prop(:key) { item.value[:id] }
            prop(:id) { item.value[:id] }
            prop(:title) { item.value[:title] }
          end
        end
      end

      attr_accessor :items, :label

      define_method(:start) { start }

      def initialize(**args)
        self.ids = start
        @label = "one"

        super
      end

      def ids=(ids)
        @items = ids.map { |id| { id: id, title: "item #{id}" } }
      end
    end

    klass.mount
  end

  def mount_conditional(start)
    row_klass = row
    box_klass = box

    klass = Class.new(Hokusai::Block) do
      template do
        child(box_klass) do
          each_child(row_klass, :items) do |item|
            show_if { visible }
            prop(:key) { item.value }
            prop(:id) { item.value }
          end
        end
      end

      attr_accessor :items, :visible

      define_method(:start) { start }

      def initialize(**args)
        @items = [1, 2]
        @visible = start

        super
      end
    end

    klass.mount
  end

  def rows(root)
    root.children[0].children
  end

  def show(root, ids)
    root.ids = ids
    Hokusai.update(root)
  end

  test "moved rows keep their loop value" do
    root = mount_list
    show(root, [1, 2, 3])
    show(root, [3, 1])

    expect(rows(root).map(&:id)).to eql([3, 1])
    expect(rows(root).map(&:title)).to eql(["item 3", "item 1"])
  end

  test "moved rows get the new value for their key" do
    root = mount_list
    show(root, [1, 2, 3])

    root.items = [{ id: 3, title: "changed" }, { id: 1, title: "item 1" }]
    Hokusai.update(root)

    expect(rows(root).map(&:title)).to eql(["changed", "item 1"])
  end

  test "destroys dropped rows, not the ones that move up" do
    root = mount_list([1, 2, 3, 4, 5])
    show(root, [4, 5])

    expect(rows(root).map(&:id)).to eql([4, 5])
    expect(destroyed.sort).to eql([1, 2, 3])
  end

  test "destroys rows that are replaced" do
    root = mount_list([4, 5])
    show(root, [8, 9])

    expect(rows(root).map(&:id)).to eql([8, 9])
    expect(destroyed.sort).to eql([4, 5])
  end

  test "mounts loop rows when show_if is true" do
    root = mount_conditional(true)

    expect(rows(root).map(&:id)).to eql([1, 2])
  end

  test "doesn't mount loop rows when show_if is false" do
    root = mount_conditional(false)

    expect(rows(root).size).to eql(0)
  end

  test "adding to a loop with a false show_if mounts nothing" do
    root = mount_conditional(false)

    root.items = [1, 2, 3]
    Hokusai.update(root)

    expect(rows(root).size).to eql(0)
  end

  test "updates the loop parent's props when the list hasn't changed" do
    root = mount_list([1, 2])
    root.label = "two"
    Hokusai.update(root)

    expect(root.children[0].label).to eql("two")
  end

  test "toggling show_if adds and removes loop rows" do
    root = mount_conditional(false)

    root.visible = true
    Hokusai.update(root)
    expect(rows(root).map(&:id)).to eql([1, 2])

    root.visible = false
    Hokusai.update(root)
    expect(rows(root).size).to eql(0)
  end

  test "a child inside each_child gets its own loop value on mount" do
    leaf_klass = row
    box_klass = box

    klass = Class.new(Hokusai::Block) do
      template do
        child(box_klass) do
          each_child(box_klass, :items) do |item|
            prop(:key) { item.value }

            child(leaf_klass) do
              prop(:id) { item.value }
            end
          end
        end
      end

      attr_accessor :items

      def initialize(**args)
        @items = [1, 2, 3]

        super
      end
    end

    nested = rows(klass.mount).map { |block| block.children.map(&:id) }
    expect(nested).to eql([[1], [2], [3]])
  end
end