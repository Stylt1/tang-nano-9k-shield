module top (
    input clk,
    output [5:0] led,
    output [3:0] vga_r,
    output [3:0] vga_g,
    output [3:0] vga_b,
    output vga_hs,
    output vga_vs,
    output spi_sck,
    output spi_mosi,
    input spi_miso,
    output spi_cs1,
    input spi_int1,
    output spi_cs2,
    output sd_cs
);

    wire clk_fast;
    wire pix_clk;
    wire locked;

    pll pll1 (
        .clock_in(clk),
        .clock_out(clk_fast),
        .clock_div3(pix_clk),
        .locked(locked)
    );

    wire [15:0] sw;
    wire link;

    spi spi1 (
        .clk(pix_clk),
        .miso(spi_miso),
        .int1(spi_int1),
        .sck(spi_sck),
        .cs(spi_cs1),
        .sw(sw),
        .link(link)
    );

    assign spi_mosi = 0;
    assign spi_cs2 = 1;
    assign sd_cs = 1;

    assign led[0] = ~link;
    assign led[1] = ~sw[0];
    assign led[2] = ~sw[1];
    assign led[3] = ~sw[2];
    assign led[4] = ~sw[3];
    assign led[5] = ~sw[4];

    reg [9:0] x = 0;
    reg [9:0] y = 0;

    always @(posedge pix_clk) begin
        if (x == 799) begin
            x <= 0;
            if (y == 524)
                y <= 0;
            else
                y <= y + 1;
        end else begin
            x <= x + 1;
        end
    end

    reg [4:0] n = 0;
    reg [11:0] waddr = 0;
    reg [15:0] wdata = 0;
    reg we = 0;
    reg [3:0] h;
    reg [7:0] hex_char;

    always @(*) begin
        if (n == 16)
            h = sw[15:12];
        else if (n == 17)
            h = sw[11:8];
        else if (n == 18)
            h = sw[7:4];
        else
            h = sw[3:0];

        if (h < 10)
            hex_char = 48 + h;
        else
            hex_char = 55 + h;
    end

    always @(posedge pix_clk) begin
        we <= 1;

        if (n == 26)
            n <= 0;
        else
            n <= n + 1;

        if (n < 16) begin
            waddr <= 8 * 128 + 9 + n * 4;
            if (link == 0)
                wdata <= {8'h08, 8'h2D};
            else if (sw[n[3:0]] == 1)
                wdata <= {8'h20, 8'h31};
            else
                wdata <= {8'h4F, 8'h30};
        end else if (n < 20) begin
            waddr <= 12 * 128 + 16 + (n - 16);
            if (link == 0)
                wdata <= {8'h08, 8'h2D};
            else
                wdata <= {8'h0E, hex_char};
        end else begin
            waddr <= 14 * 128 + 16 + (n - 20);
            if (link == 1) begin
                case (n)
                    20: wdata <= {8'h0A, "O"};
                    21: wdata <= {8'h0A, "K"};
                    default: wdata <= {8'h0A, " "};
                endcase
            end else begin
                case (n)
                    20: wdata <= {8'h0C, "N"};
                    21: wdata <= {8'h0C, "O"};
                    22: wdata <= {8'h0C, " "};
                    23: wdata <= {8'h0C, "L"};
                    24: wdata <= {8'h0C, "I"};
                    25: wdata <= {8'h0C, "N"};
                    default: wdata <= {8'h0C, "K"};
                endcase
            end
        end
    end

    wire [11:0] raddr;
    wire [15:0] rdata;
    wire [7:0] bits;

    assign raddr = {y[8:4], x[9:3]};

    text_ram ram1 (
        .clk(pix_clk),
        .we(we),
        .waddr(waddr),
        .wdata(wdata),
        .raddr(raddr),
        .rdata(rdata)
    );

    font_rom font1 (
        .clk(pix_clk),
        .ascii(rdata[6:0]),
        .row(y[3:0]),
        .bits(bits)
    );

    wire hs;
    wire vs;
    wire on;
    wire box;

    assign hs = ~(x >= 656 && x < 752);
    assign vs = ~(y >= 490 && y < 492);
    assign on = x < 640 && y < 480;
    assign box = x >= 64 && x < 576 && y >= 304 && y < 432;

    reg [2:0] x1, x2;
    reg hs1, hs2, hs3;
    reg vs1, vs2, vs3;
    reg on1, on2;
    reg box1, box2;
    reg [7:0] attr;
    reg [3:0] color;
    reg [11:0] rgb;
    reg [11:0] rgb_out;

    always @(*) begin
        if (bits[7 - x2] == 1)
            color = attr[3:0];
        else
            color = attr[7:4];

        case (color)
            0: rgb = 12'h000;
            1: rgb = 12'h00A;
            2: rgb = 12'h0A0;
            3: rgb = 12'h0AA;
            4: rgb = 12'hA00;
            5: rgb = 12'hA0A;
            6: rgb = 12'hA50;
            7: rgb = 12'hAAA;
            8: rgb = 12'h555;
            9: rgb = 12'h55F;
            10: rgb = 12'h5F5;
            11: rgb = 12'h5FF;
            12: rgb = 12'hF55;
            13: rgb = 12'hF5F;
            14: rgb = 12'hFF5;
            default: rgb = 12'hFFF;
        endcase
    end

    always @(posedge pix_clk) begin
        x1 <= x[2:0];
        x2 <= x1;
        attr <= rdata[15:8];

        hs1 <= hs;
        hs2 <= hs1;
        hs3 <= hs2;
        vs1 <= vs;
        vs2 <= vs1;
        vs3 <= vs2;
        on1 <= on;
        on2 <= on1;
        box1 <= box;
        box2 <= box1;

        if (on2 == 0)
            rgb_out <= 0;
        else if (box2 == 1)
            rgb_out <= {sw[3:0], sw[7:4], sw[11:8]};
        else
            rgb_out <= rgb;
    end

    assign vga_hs = hs3;
    assign vga_vs = vs3;
    assign vga_r = rgb_out[11:8];
    assign vga_g = rgb_out[7:4];
    assign vga_b = rgb_out[3:0];

endmodule
