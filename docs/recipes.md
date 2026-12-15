# Common Recipes / Idioms

## Setting height on a node programmatically

hokusai-pocket has a single cascading render every tick instead of a compositing process.
In the render, parents nodes are aware of their height/width and use those values to allocate height/width for each of their children.

While this keeps the loop running fast, it can lead to odd outcomes when using blocks that depend on a variable height of children,
such as [Panel](/api/Hokusai/Blocks/Panel) or [Dynamic](/api/Hokusai/Blocks/Dynamic).

In a panel, all child heights but be explicitly known.  
While blocks like `Hokusai::Blocks::Text` automatically set their node height after wrapping, if a text is used as a child of another block, that height will be lost.

Consider the following

```ruby
class Test < Hokusai::Block
  template <<-EOF
  [template]
    panel
      text { :content="first" }
      text { :content="second" }
      vblock { :height="updated_height" }
        text { :content="third" @height_updated="on_height_updated" }
  EOF

  uses(
    panel: Hokusai::Blocks::Panel
    text: Hokusai::Blocks::Text,
    vblock: Hokusai::Blocks::Vblock,
  )

  def first
    "This is a first phrase"
  end

  def second
    "This is a second phrase"
  end

  def third
    "This is a third phrase"
  end

  def on_height_updated(height)
    @third_height = height
  end

  def updated_height
    @third_height || 0.0
  end
end
```

Notice how the third text is wrapped under a Vblock, which does not attempt to read the heights of it's children.

A better way of dealing with dynamic heights is to write a wrapper block.

```ruby
class Wrapper < Hokusai::Block
  template <<-EOF
  [template]
    vblock
      text { :content="content" @height_updated="update_height" }
  EOF

  uses(
    text: Hokusai::Blocks::Text,
    vblock: Hokusai::Blocks::Vblock,
  )

  computed! :content

  def update_height(height)
    # any prop can be set in the block using node.meta
    node.meta.set_prop(:height, height)
  end
end
```

Now our Test block can use the wrapped component.

```ruby
class Test < Hokusai::Block
  template <<-EOF
  [template]
    panel
      text { :content="first" }
      text { :content="second" }
      wrapped { :content="third" }
  EOF

  uses(
    panel: Hokusai::Blocks::Panel
    text: Hokusai::Blocks::Text,
    wrapped: Wrapper,
  )
```

Wrapping components and programatically adjusting height the current best way to handle siblings that have dynamic heights.

## Using the template DSL instead of a template string

hokusai-pocket provides a DSL for composing templates instead of using markup.

The template DSL can inline event handlers and props, and are especially helpful when using loops.

```ruby
class Test < Hokusai::Block
  template do
    child(Hokusai::Blocks::Panel) do
      each_child(Hokusai::Blocks::Text, :list) do |item|
        prop :key do
          item.value
        end
      
        prop :content do
          item.value
        end

        on :click do |event|
          puts "Clicked #{event.pos.x} #{event.pos.y} for #{item.value}"
        end
      end
    end
  end

  def list
   %w[one two buckle my shoe]
  end
end
```

## Making an HTTP request

Let's say you want to populate the ui based on an HTTP request.  We can use [Hokusai::Block#fetch](api/Hokusai/Block.html#fetch-url-opts-path-block)
from any instance method in the block.

For instance, we can put a fetch on mount and populate a list of todos.

```ruby
class Test < Hokusai::Block
  template do
    child(Hokusai::Blocks::Panel) do
      each_child(Hokusai::Blocks::Text, :list) do |item|
        prop :key do
          item.value[:id]
        end
      
        prop :content do
          item.value[:title]
        end

        on :click do |event|
          puts "Clicked #{event.pos.x} #{event.pos.y} for #{item.value.to_s}"
        end
      end
    end
  end

  def list
    @list || []
  end

  def on_mounted
    fetch("https://jsonplaceholder.typicode.com/todos", { method: "GET" }) do |res|
      @list = res.json
    end
  end
end
```

Note: fetch will populate a temporary file with the result, and the callback will have a handle to that file.
After the request is read, Hokusai will attempt to clean up/remove the temporary file.

## Async work

You can run a job on the libuv loop from a block.
Jobs are declared at the class level, and can be run from the instance.

Warning: Don't run jobs from any method that is computed or rendered, as those run 
normally at 60fps.  Run them from event handlers and hooks.

Note: the job class method callback can't contain closures.

```ruby
class Foo < Hokusai::Block
  #...
  job :some_blocking_job do |state|
    i = 0
    res = 0
    while i < 10000
      res += state[:count]
      i += 1
    end

    res
  end

  def on_mounted
    run :some_blocking_job, 5 do |result|
      @hey = result
    end
  end
end
```

## Writing E2E tests

`hokusai-pocket` has a [test runner](https://github.com/skinnyjames/mruby-bin-theorem) embedded in it.  There is initial support for e2e tests.

The [Hokusai::Automation::Testing](/api/Hokusai/Automation/Testing) module can be mixed into your test classes to expose a method that will spin up your app and allow you to make requests against it. 

Example

```ruby
# counter_test.rb
class CounterTest
  include Theorem::Hypothesis
  include Hokusai::Automation::Testing

  let(:counter) do
    klass = Class.new(Hokusai::Block) do
      template <<-EOF
      [template]
        vblock
          text#count { :content="count.to_s" }
        hblock
          vblock#inc {@click="increment"}
            empty
          vblock#dec {@click="decrement"}
            empty
      EOF

      uses(
        vblock: Hokusai::Blocks::Vblock,
        hblock: Hokusai::Blocks::Hblock,
        empty: Hokusai::Blocks::Empty,
        text: Hokusai::Blocks::Text,
      )
      
      attr_accessor :count
      def initialize(**args)
        @count = 0
        super
      end

      def increment(e) = self.count += 1
      def decrement(e) = self.count -= 1
    end
    
    klass
  end

  test "tests client" do
    with_app(counter, width: 500, height: 500) do |client, counter|
      client.block("#inc") do |block|
        4.times do
          block.click
        end
      end
      
      # check the component state directly
      expect(counter.count).to eql(4)
      # check the text component prop
      expect(client.block("#count").prop("content")).to eql("4")
    end
  end
end

CounterTest.run!.each do |complete|
  puts "#{complete.full_name} > #{complete.failed? ? "failed" : "passed"}"
end
```

`hokusai-pocket run:target=counter_test.rb` # => _CounterTest tests client > passed_
