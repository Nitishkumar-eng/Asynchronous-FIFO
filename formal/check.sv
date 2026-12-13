// Independent arbitrary clock transitions. A stutter is legal on either clock.
module check #(parameter A=1, W=1)
    (input wire tick_w, tick_r, push, pop, input wire [W-1:0] wdata,
     output wire bad, reached);
    localparam D=1<<A;
    reg wclk=0, rclk=0, run=0;
    wire [W-1:0] rdata;
    wire full, empty;
    async_fifo #(.WIDTH(W),.ADDR_BITS(A)) dut(
        .wclk(wclk),.wrst_n(run),.push(push),.wdata(wdata),.full(full),
        .rclk(rclk),.rrst_n(run),.pop(pop),.rdata(rdata),.empty(empty));
    wire put=run && !wclk && tick_w && push && !full;
    wire get=run && !rclk && tick_r && pop && !empty;
    reg [A:0] used=0;
    reg [D*W-1:0] queue=0;
    reg [W-1:0] expected=0;
    reg filled=0, collision=0;
    // Independent shift queue, youngest element at the low end.
    always @($global_clock) begin
        run<=1;
        wclk<=run && (wclk ^ tick_w);
        rclk<=run && (rclk ^ tick_r);
        used<=used+put-get;
        if (put) queue<=(queue<<W) | wdata;
        if (get) expected<=queue[(used-1'b1)*W+:W];
        if (full && used==D) filled<=1;
        if (put && get) collision<=1;
    end
    assign bad=run && ((used>D) || (used==D && !full) ||
                       (used==0 && !empty) || (rdata!=expected));
    assign reached=filled && used==0 && empty && collision;
endmodule
