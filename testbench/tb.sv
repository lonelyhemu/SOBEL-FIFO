`timescale 1ns/1ps
module pipe_case #(parameter W = 64, parameter H = 48, parameter DEPTH = 16, parameter NAME = 0, parameter STALL = 1)(
  input wire clk, input wire rst_n, input wire start, output reg done);
  localparam INPUT_TOTAL = W * H;
  localparam OUTPUT_TOTAL = (W-2) * (H-2);
  reg s_valid; reg [7:0] s_data; reg s_last; wire s_ready;
  wire [7:0] dout; wire dout_valid, dout_last; wire [31:0] fmax;
  reg sink_stall; reg [31:0] cyc; reg [31:0] nout, mism; reg [31:0] t_first, t_last, t_start;
  reg [31:0] tlast_count; reg running, last_ok, printed;
  top #(.W(W),.H(H),.DEPTH(DEPTH)) dut (.clk(clk),.rst_n(rst_n),.s_valid(s_valid),.s_data(s_data),.s_last(s_last),.s_ready(s_ready),.sink_stall(sink_stall),.dout(dout),.dout_valid(dout_valid),.dout_last(dout_last),.fifo_max_occ(fmax));
  function [7:0] pixel_at; input integer y; input integer x; integer v;
    begin v = (x*3 + y*5 + (x*y)%17) % 256; pixel_at = v; end endfunction
  function [7:0] golden; input integer y; input integer x;
    integer p00,p01,p02,p10,p12,p20,p21,p22,gx,gy,m;
    begin
      p00 = pixel_at(y-1,x-1); p01 = pixel_at(y-1,x); p02 = pixel_at(y-1,x+1);
      p10 = pixel_at(y,x-1); p12 = pixel_at(y,x+1);
      p20 = pixel_at(y+1,x-1); p21 = pixel_at(y+1,x); p22 = pixel_at(y+1,x+1);
      gx = (p02 + 2*p12 + p22) - (p00 + 2*p10 + p20);
      gy = (p20 + 2*p21 + p22) - (p00 + 2*p01 + p02);
      m = ((gx < 0) ? -gx : gx) + ((gy < 0) ? -gy : gy);
      golden = (m > 255) ? 8'd255 : m[7:0];
    end endfunction
  always @(cyc) sink_stall = (STALL != 0) ? (((cyc % 17) < 3) || ((cyc % 31) >= 25)) : 1'b0;
  integer sent;
  initial begin
    s_valid = 0; s_data = 0; s_last = 0; sent = 0;
    wait (rst_n); wait (start);
    @(negedge clk);
    while (sent < INPUT_TOTAL) begin
      s_valid = 1; s_data = pixel_at(sent / W, sent % W); s_last = (sent == INPUT_TOTAL-1);
      @(posedge clk);
      if (s_ready) sent = sent + 1;
      @(negedge clk);
    end
    s_valid = 0; s_last = 0;
  end
  always @(posedge clk) begin
    if (!rst_n) begin
      cyc <= 0; nout <= 0; mism <= 0; t_first <= 0; t_last <= 0; t_start <= 0; tlast_count <= 0;
      running <= 0; done <= 0; last_ok <= 0; printed <= 0;
    end else begin
      cyc <= cyc + 1;
      if (start && !running) begin running <= 1; t_start <= cyc; end
      if (dout_valid) begin
        if (nout == 0) t_first <= cyc - t_start;
        if (dout !== golden(1 + nout / (W-2), 1 + nout % (W-2))) begin
          mism <= mism + 1;
        end
        if (dout_last) begin
          tlast_count <= tlast_count + 1;
          if (nout != OUTPUT_TOTAL-1) $error("E08 case %0d: early TLAST at pixel %0d", NAME, nout);
        end
        if ((nout == OUTPUT_TOTAL-1) && !dout_last) $error("E08 case %0d: missing TLAST", NAME);
        if ((nout == OUTPUT_TOTAL-1) && dout_last && (tlast_count == 0)) last_ok <= 1;
        nout <= nout + 1;
        if (nout == OUTPUT_TOTAL-1) begin
          t_last <= cyc - t_start;
          if (!(dout_last && (tlast_count == 0))) $error("E08 case %0d: incorrect TLAST count", NAME);
          done <= 1;
        end
      end
      if (done && !printed) begin
        printed <= 1;
        $display("CASE %0d | %0dx%0d | FIFO %0d | stall %0d | out %0d/%0d | mism %0d | first %0d | frame %0d | maxfifo %0d | TLAST %0s",
          NAME, W, H, DEPTH, STALL, nout, OUTPUT_TOTAL, mism, t_first, t_last, fmax, last_ok ? "OK" : "BAD");
      end
    end
  end
endmodule

module tb_pipeline;
  reg clk = 0; reg rst_n = 0; reg start = 0;
  wire [15:0] done;
  always #5 clk = ~clk;
  pipe_case #(.W(32),.H(24),.DEPTH(16),.NAME(0)) c0(clk,rst_n,start,done[0]);
  pipe_case #(.W(32),.H(24),.DEPTH(2),.NAME(1)) c1(clk,rst_n,start,done[1]);
  pipe_case #(.W(64),.H(48),.DEPTH(16),.NAME(2)) c2(clk,rst_n,start,done[2]);
  pipe_case #(.W(64),.H(48),.DEPTH(2),.NAME(3)) c3(clk,rst_n,start,done[3]);
  pipe_case #(.W(128),.H(96),.DEPTH(16),.NAME(4)) c4(clk,rst_n,start,done[4]);
  pipe_case #(.W(128),.H(96),.DEPTH(2),.NAME(5)) c5(clk,rst_n,start,done[5]);
  pipe_case #(.W(320),.H(240),.DEPTH(16),.NAME(6)) c6(clk,rst_n,start,done[6]);
  pipe_case #(.W(320),.H(240),.DEPTH(2),.NAME(7)) c7(clk,rst_n,start,done[7]);
  // extra: always-ready sink (no stalls) for throughput baseline
  pipe_case #(.W(32),.H(24),.DEPTH(16),.NAME(8),.STALL(0)) c8(clk,rst_n,start,done[8]);
  pipe_case #(.W(64),.H(48),.DEPTH(16),.NAME(9),.STALL(0)) c9(clk,rst_n,start,done[9]);
  pipe_case #(.W(128),.H(96),.DEPTH(16),.NAME(10),.STALL(0)) c10(clk,rst_n,start,done[10]);
  pipe_case #(.W(320),.H(240),.DEPTH(16),.NAME(11),.STALL(0)) c11(clk,rst_n,start,done[11]);
  assign done[15:12] = 4'hF;
  initial begin
    #52 rst_n = 1; #20 start = 1; #10 start = 0;
    wait (&done);
    #50 $finish;
  end
  initial begin #20000000; $display("TIMEOUT"); $finish; end
endmodule
