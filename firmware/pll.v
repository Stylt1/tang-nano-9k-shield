module pll(
        input  clock_in,
        output clock_out,
        output clock_div3,
        output locked
    );

    rPLL #(
        .FCLKIN("27.0"),
        .IDIV_SEL(4),
        .FBDIV_SEL(13),
        .ODIV_SEL(8)
    ) pll (.CLKOUTP(), .CLKOUTD(), .CLKOUTD3(clock_div3), .RESET(1'b0), .RESET_P(1'b0), .CLKFB(1'b0), .FBDSEL(6'b0), .IDSEL(6'b0), .ODSEL(6'b0), .PSDA(4'b0), .DUTYDA(4'b0), .FDLY(4'b0),
        .CLKIN(clock_in),
        .CLKOUT(clock_out),
        .LOCK(locked)
    );

endmodule
