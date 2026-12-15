class CounterTest < Hokusai::Test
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
    with_app(counter, width: 500, height: 500) do |client, block|
      client.block("#inc") do |block|
        4.times do
          block.click
        end
      end
      
      expect(block.count).to eql(4)
      expect(client.block("#count").prop("content")).to eql("4")
    end
  end
end
