module spi (
    input clk,
    input miso,
    input int1,
    output reg sck,
    output reg cs,
    output reg [15:0] sw,
    output reg link
);

    reg [14:0] ms_cnt = 0;
    reg [3:0] div = 0;
    reg [5:0] bit_cnt = 0;
    reg [31:0] data = 0;
    reg [1:0] state = 0;
    reg [21:0] timeout = 0;
    reg int_a = 1;
    reg int_b = 1;
    reg miso_a = 0;
    reg miso_b = 0;
    reg can_start = 1;

    initial begin
        sck = 1;
        cs = 1;
        sw = 0;
        link = 0;
    end

    always @(posedge clk) begin
        int_a <= int1;
        int_b <= int_a;
        miso_a <= miso;
        miso_b <= miso_a;

        if (ms_cnt < 25200)
            ms_cnt <= ms_cnt + 1;

        if (int_b == 1)
            can_start <= 1;

        if (timeout < 2520000)
            timeout <= timeout + 1;
        else
            link <= 0;

        if (state == 0) begin
            cs <= 1;
            sck <= 1;
            div <= 0;
            bit_cnt <= 0;
            if (ms_cnt == 25200 && int_b == 0 && can_start == 1) begin
                cs <= 0;
                ms_cnt <= 0;
                can_start <= 0;
                state <= 1;
            end
        end

        if (state == 1) begin
            if (div == 11) begin
                div <= 0;
                if (sck == 1) begin
                    if (bit_cnt == 32) begin
                        cs <= 1;
                        state <= 2;
                    end else begin
                        sck <= 0;
                    end
                end else begin
                    sck <= 1;
                    data <= {data[30:0], miso_b};
                    bit_cnt <= bit_cnt + 1;
                end
            end else begin
                div <= div + 1;
            end
        end

        if (state == 2) begin
            if (data[31:24] == 8'hA5) begin
                if (data[7:0] == (data[23:16] ^ data[15:8] ^ 8'h5A)) begin
                    sw <= data[23:8];
                    link <= 1;
                    timeout <= 0;
                end
            end
            state <= 0;
        end
    end

endmodule
