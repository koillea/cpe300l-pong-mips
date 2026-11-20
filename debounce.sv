module debounce #(parameter N = 1000000) (
  input  logic clk,
  input  logic reset,
  input  logic key_n,
  output logic btn
);
  logic s0, s1;
  logic [$clog2(N)-1:0] count;

  always_ff @(posedge clk) begin
    s0 <= ~key_n;
    s1 <= s0;
  end

  always_ff @(posedge clk, posedge reset)
    if (reset) begin
      count <= 0;
      btn   <= 0;
    end else if (s1 == btn)
      count <= 0;
    else if (count == N - 1) begin
      count <= 0;
      btn   <= s1;
    end else
      count <= count + 1;
endmodule
