// Depth is 2**ADDR_BITS. Assert both resets together, release locally.
module async_fifo #(parameter WIDTH=16, ADDR_BITS=3) (
    input wire wclk, wrst_n, push,
    input wire [WIDTH-1:0] wdata,
    output reg full,
    input wire rclk, rrst_n, pop,
    output reg [WIDTH-1:0] rdata,
    output reg empty
);
    localparam DEPTH = 1 << ADDR_BITS;
    localparam [ADDR_BITS:0] WRAP_MASK = 3 << (ADDR_BITS-1);
    reg [WIDTH-1:0] mem [0:DEPTH-1];
    reg [ADDR_BITS:0] wbin, rbin, wgray, rgray;
    (* ASYNC_REG = "TRUE" *) reg [ADDR_BITS:0] rs1, rs2, ws1, ws2;
    wire write_ok = push && !full;
    wire read_ok = pop && !empty;
    wire [ADDR_BITS:0] wn = wbin + write_ok;
    wire [ADDR_BITS:0] rn = rbin + read_ok;
    wire [ADDR_BITS:0] wg = wn ^ (wn >> 1);
    wire [ADDR_BITS:0] rg = rn ^ (rn >> 1);

    // Only registered Gray pointers cross the synchronizers.
    always @(posedge wclk or negedge wrst_n)
        if (!wrst_n) begin
            rs1 <= 0;
            rs2 <= 0;
            wbin <= 0;
            wgray <= 0;
            full <= 0;
        end else begin
            rs1 <= rgray;
            rs2 <= rs1;
            wbin <= wn;
            wgray <= wg;
            // A full lap in binary flips the two upper Gray bits.
            full <= (wg == (rs2 ^ WRAP_MASK));
        end

    always @(posedge rclk or negedge rrst_n)
        if (!rrst_n) begin
            ws1 <= 0;
            ws2 <= 0;
            rbin <= 0;
            rgray <= 0;
            empty <= 1;
        end else begin
            ws1 <= wgray;
            ws2 <= ws1;
            rbin <= rn;
            rgray <= rg;
            empty <= (rg == ws2);
        end

    always @(posedge wclk)
        if (wrst_n && write_ok) mem[wbin[ADDR_BITS-1:0]] <= wdata;

    always @(posedge rclk or negedge rrst_n)
        if (!rrst_n) rdata <= 0;
        else if (read_ok) rdata <= mem[rbin[ADDR_BITS-1:0]];
endmodule
