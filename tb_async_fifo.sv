`timescale 1ns/1ps
module tb_async_fifo #(parameter W=3, R=5, A=3);
    bit wclk, rclk, wrst_n, rrst_n, push, pop;
    bit [15:0] wdata;
    wire full, empty;
    wire [15:0] rdata;
    async_fifo #(.ADDR_BITS(A)) dut(.*);
    always #W wclk=~wclk;
    always #R rclk=~rclk;
    integer sent=0, received=0, blocked=0;
    localparam N=2048;
    // Monotonic sequence numbers are a reference stream. Nonblocking
    // counters ensure coincident edges observe the same pre-edge state.
    always @(posedge wclk) if (wrst_n && push) begin
        if (full) blocked<=blocked+1;
        else begin
            if (sent-received >= (1<<A)) $fatal(1,"overflow");
            sent<=sent+1;
        end
    end
    always @(posedge rclk) if (rrst_n && pop && !empty) begin
        if (received>=sent) $fatal(1,"underflow");
        received<=received+1;
        #1;
        if (rdata!==received[15:0]) $fatal(1,"expected %d got %h",received,rdata);
    end
    initial begin
        repeat(4) @(negedge wclk);
        wrst_n=1;
        while (sent<N) begin
            @(negedge wclk);
            push=(sent<N) && (sent<(1<<A) || $urandom_range(0,3)!=0);
            wdata=sent+1;
        end
        push=0;
    end
    initial begin
        repeat(4) @(negedge rclk);
        rrst_n=1;
        pop=1;
        repeat(2) @(negedge rclk);
        pop=0;
        wait(full);
        repeat(5) @(negedge wclk);
        if (!full || blocked==0) $fatal(1,"full not exercised");
        while (received<N) begin
            @(negedge rclk);
            pop=$urandom_range(0,3)!=0;
        end
        pop=1;
        repeat(6) @(negedge rclk);
        if (!empty || full || sent!=N || received!=N) $fatal(1,"drain");
        $display("PASS depth=%0d W=%0d R=%0d words=%0d",1<<A,W,R,received);
        $finish;
    end
    initial #1000000 $fatal(1,"timeout");
endmodule
