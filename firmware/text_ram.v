module text_ram (
    input             clk, we,
    input      [11:0] waddr,
    input      [15:0] wdata,

    input      [11:0] raddr,
    output reg [15:0] rdata
);

    reg [15:0] text [0:4095];

    initial $readmemh("text.hex", text);

    always @(posedge clk) begin
        if (we) text[waddr] <= wdata;
        rdata <= text[raddr];
    end
endmodule
