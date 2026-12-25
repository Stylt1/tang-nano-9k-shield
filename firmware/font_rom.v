// font_rom.v - fontova ROM (font8x16.hex)
module font_rom (
    input clk,
    input [6:0] ascii,
    input [3:0] row,
    output reg [7:0] bits
);
    reg [7:0] font [0:2047];
    initial $readmemh("font8x16.hex", font);

    always @(posedge clk) bits <= font[{ascii[6:0], row[3:0]}];
    // pixel = bits[7 - x[2:0]];
endmodule