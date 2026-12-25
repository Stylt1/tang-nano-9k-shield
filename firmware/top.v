// 10 - VGA textovy rezim: 640x480 @ 60 Hz, 80x30 znakov, 16 farieb popredia/pozadia
`default_nettype none

module top (
    input  wire       clk,      // 27 MHz
    output wire [3:0] vga_r,
    output wire [3:0] vga_g,
    output wire [3:0] vga_b,
    output wire       vga_hs,
    output wire       vga_vs
);
    // PLL: pix_clk = 25,2 MHz
    wire clk_fast, pix_clk, locked;

    pll u_pll (
        .clock_in  (clk),
        .clock_out (clk_fast),
        .clock_div3(pix_clk),
        .locked    (locked)
    );

    localparam  HS_VISIBLE = 640, HS_FRONT = 656, HS_SYNC = 752, HS_BACK = 800,
                VS_VISIBLE = 480, VS_FRONT = 490, VS_SYNC = 492, VS_BACK = 525;

    reg [9:0] hs_counter = 0;
    reg [9:0] vs_counter = 0;

    // signaly medzi modulmi - deklarovane PRED pouzitim
    wire [11:0] raddr = {vs_counter[8:4], hs_counter[9:3]};  // riadok*128 + stlpec
    wire [3:0]  row   = vs_counter[3:0];                     // riadok v znaku 0..15
    wire [15:0] rdata;                                       // [15:12] pozadie, [11:8] popredie, [7:0] ASCII
    wire [7:0]  bits;                                        // 8 pixelov riadku glyfu

    // Text RAM (1 takt citania)
    text_ram ram (
        .clk  (pix_clk),
        .we   (1'b0),       // zatial nic nezapisujeme
        .waddr(12'd0),
        .wdata(16'd0),
        .raddr(raddr),
        .rdata(rdata)
    );

    // Font ROM (1 takt citania)
    font_rom rom (
        .clk  (pix_clk),
        .ascii(rdata[6:0]), // font ma 128 znakov
        .row  (row),
        .bits (bits)
    );

    // Citace
    always @(posedge pix_clk) begin
        if (hs_counter == HS_BACK - 1) begin
            hs_counter <= 0;
            if (vs_counter == VS_BACK - 1)
                vs_counter <= 0;
            else
                vs_counter <= vs_counter + 1;
        end else
            hs_counter <= hs_counter + 1;
    end

    // Signaly z aktualneho citaca (takt k)
    wire hs_raw = ~((hs_counter >= HS_FRONT) && (hs_counter < HS_SYNC));
    wire vs_raw = ~((vs_counter >= VS_FRONT) && (vs_counter < VS_SYNC));
    wire on_raw =  (hs_counter < HS_VISIBLE) && (vs_counter < VS_VISIBLE);

    // 16-farebna CGA paleta -> 12 bit RGB
    function [11:0] palette(input [3:0] i);
        case (i)
            4'h0: palette = 12'h000;  // cierna
            4'h1: palette = 12'h00A;  // modra
            4'h2: palette = 12'h0A0;  // zelena
            4'h3: palette = 12'h0AA;  // tyrkysova
            4'h4: palette = 12'hA00;  // cervena
            4'h5: palette = 12'hA0A;  // fialova
            4'h6: palette = 12'hA50;  // hneda
            4'h7: palette = 12'hAAA;  // svetlosiva
            4'h8: palette = 12'h555;  // tmavosiva
            4'h9: palette = 12'h55F;  // svetlomodra
            4'hA: palette = 12'h5F5;  // svetlozelena
            4'hB: palette = 12'h5FF;  // svetlotyrkysova
            4'hC: palette = 12'hF55;  // svetlocervena
            4'hD: palette = 12'hF5F;  // svetlofialova
            4'hE: palette = 12'hFF5;  // zlta
            4'hF: palette = 12'hFFF;  // biela
        endcase
    endfunction

    // Zarovnanie pipeline: text_ram 1 takt + font_rom 1 takt + color 1 takt
    reg [2:0]  px_d1, px_d2;
    reg [7:0]  attr_d;
    reg [2:0]  hs_d = 3'b111, vs_d = 3'b111, on_d = 3'b000;
    reg [11:0] color;

    always @(posedge pix_clk) begin
        px_d1  <= hs_counter[2:0];            // k   -> k+1
        px_d2  <= px_d1;                      // k+1 -> k+2, sedi s bits
        attr_d <= rdata[15:8];                // k+1 -> k+2, sedi s bits

        color  <= bits[7 - px_d2] ? palette(attr_d[3:0])    // popredie
                                  : palette(attr_d[7:4]);   // pozadie

        hs_d   <= {hs_d[1:0], hs_raw};        // 3 takty, rovnako ako color
        vs_d   <= {vs_d[1:0], vs_raw};
        on_d   <= {on_d[1:0], on_raw};
    end

    // Vystupy
    assign vga_hs = hs_d[2];
    assign vga_vs = vs_d[2];
    assign vga_r  = on_d[2] ? color[11:8] : 4'h0;
    assign vga_g  = on_d[2] ? color[7:4]  : 4'h0;
    assign vga_b  = on_d[2] ? color[3:0]  : 4'h0;
endmodule

`default_nettype wire
