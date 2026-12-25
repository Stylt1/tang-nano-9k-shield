// text_ram.v - textova pamat (semi-dual-port RAM)
// bunka 16 bitov: [15:12] pozadie, [11:8] popredie, [7:0] ASCII
module text_ram (
    input             clk, we,
    input      [11:0] waddr,
    input      [15:0] wdata,
    // citanie (VGA)
    input      [11:0] raddr,
    output reg [15:0] rdata
);

    reg [15:0] text [0:4095];   // 4096 policok x 16 bitov

    // zakladne data - nahraju sa do BRAM pri konfiguracii FPGA
    initial $readmemh("text.hex", text);

    always @(posedge clk) begin
        if (we) text[waddr] <= wdata;
        rdata <= text[raddr];
    end
endmodule
