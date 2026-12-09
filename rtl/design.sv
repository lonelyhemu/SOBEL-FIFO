`timescale 1ns/1ps
module sobel3x3 #(parameter W = 64, parameter H = 48) (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       s_tvalid,
  input  wire [7:0] s_tdata,
  input  wire       s_tlast,
  output wire       s_tready,
  output reg        m_tvalid,
  output reg  [7:0] m_tdata,
  output reg        m_tlast,
  input  wire       m_tready
);
 reg [7:0] lb1 [0:W-1];
reg [7:0] lb2 [0:W-1];
localparam CW = (W <= 1) ? 1 : $clog2(W);
localparam RH = (H <= 1) ? 1 : $clog2(H);
reg [CW-1:0] col;
reg [RH-1:0] row;
reg [7:0] tL, tC, mL, mC, bL, bC;
  wire adv = ~m_tvalid | m_tready;
  assign s_tready = adv;
  wire fire = s_tvalid & adv;
  wire [7:0] tR = lb2[col];
  wire [7:0] mR = lb1[col];
  wire [7:0] bR = s_tdata;
  wire [10:0] sx_r = {3'b000, tR} + {2'b00, mR, 1'b0} + {3'b000, bR};
  wire [10:0] sx_l = {3'b000, tL} + {2'b00, mL, 1'b0} + {3'b000, bL};
  wire [10:0] sy_b = {3'b000, bL} + {2'b00, bC, 1'b0} + {3'b000, bR};
  wire [10:0] sy_t = {3'b000, tL} + {2'b00, tC, 1'b0} + {3'b000, tR};
  wire [10:0] ax = (sx_r > sx_l) ? (sx_r - sx_l) : (sx_l - sx_r);
  wire [10:0] ay = (sy_b > sy_t) ? (sy_b - sy_t) : (sy_t - sy_b);
  wire [11:0] mag = ax + ay;
  wire [7:0] pix = (mag > 12'd255) ? 8'd255 : mag[7:0];
  wire win_valid = (row >= 2) && (col >= 2);
  always @(posedge clk) begin
    if (!rst_n) begin
      col <= 0; row <= 0;
      m_tvalid <= 1'b0; m_tdata <= 8'd0; m_tlast <= 1'b0;
      tL <= 0; tC <= 0; mL <= 0; mC <= 0; bL <= 0; bC <= 0;
    end else begin
      if (m_tready) m_tvalid <= 1'b0;
      if (fire) begin
        lb2[col] <= lb1[col];
        lb1[col] <= bR;
        tL <= tC; tC <= tR;
        mL <= mC; mC <= mR;
        bL <= bC; bC <= bR;
        m_tvalid <= win_valid;
        m_tdata <= pix;
        m_tlast <= (row == H - 1) && (col == W - 1);
        if (s_tlast || (col == W - 1)) begin
          col <= 0;
          row <= (s_tlast || row == H - 1) ? 0 : row + 1'b1;
        end else begin
          col <= col + 1;
        end
      end
    end
  end
endmodule

module axis_fifo #(parameter DEPTH = 16) (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       s_tvalid,
  input  wire [7:0] s_tdata,
  input  wire       s_tlast,
  output wire       s_tready,
  output wire       m_tvalid,
  output wire [7:0] m_tdata,
  output wire       m_tlast,
  input  wire       m_tready,
  output reg [31:0] occ,
  output reg [31:0] max_occ
);
  reg [8:0] mem [0:DEPTH-1];
  localparam PW = (DEPTH <= 1) ? 1 : $clog2(DEPTH);
reg [PW-1:0] wp, rp;
  wire full = (occ == DEPTH);
  wire empty = (occ == 0);
  assign s_tready = ~full;
  assign m_tvalid = ~empty;
  assign {m_tlast, m_tdata} = mem[rp];
  wire push = s_tvalid & ~full;
  wire pop = m_tready & ~empty;
  wire [31:0] occ_n = occ + (push ? 1 : 0) - (pop ? 1 : 0);
  always @(posedge clk) begin
    if (!rst_n) begin
      wp <= 0; rp <= 0; occ <= 0; max_occ <= 0;
    end else begin
      if (push) begin
        mem[wp] <= {s_tlast, s_tdata};
        wp <= (wp == DEPTH-1) ? 0 : wp + 1;
      end
      if (pop) rp <= (rp == DEPTH-1) ? 0 : rp + 1;
      occ <= occ_n;
      if (occ_n > max_occ) max_occ <= occ_n;
    end
  end
endmodule

module axis_slave (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       stall,
  input  wire       s_tvalid,
  input  wire [7:0] s_tdata,
  input  wire       s_tlast,
  output wire       s_tready,
  output wire [7:0] dout,
  output wire       dout_valid
);
  localparam [1:0] IDLE = 2'b00, STORE = 2'b01;
  reg [1:0] state, nxt_state;
  always @(posedge clk) begin
    if (!rst_n) state <= IDLE; else state <= nxt_state;
  end
  always @(*) begin
    nxt_state = state;
    case (state)
      IDLE: if (s_tvalid) nxt_state = STORE;
      STORE: if (s_tvalid && s_tready && s_tlast) nxt_state = IDLE;
      default: nxt_state = IDLE;
    endcase
  end
  assign s_tready = (state == STORE) && !stall;
  assign dout_valid = s_tvalid && s_tready;
  assign dout = dout_valid ? s_tdata : 8'h00;
endmodule

module top #(parameter W = 64, parameter H = 48, parameter DEPTH = 16)(
  input  wire       clk,
  input  wire       rst_n,
  input  wire       s_valid,
  input  wire [7:0] s_data,
  input  wire       s_last,
  output wire       s_ready,
  input  wire       sink_stall,
  output wire [7:0] dout,
  output wire       dout_valid,
  output wire       dout_last,
  output wire [31:0] fifo_max_occ
);
  wire b_valid, b_last, b_ready;
  wire [7:0] b_data;
  wire c_valid, c_last, c_ready;
  wire [7:0] c_data;
  wire [31:0] occ, max_occ;
  sobel3x3 #(.W(W),.H(H)) u_s (.clk(clk),.rst_n(rst_n),.s_tvalid(s_valid),.s_tdata(s_data),.s_tlast(s_last),.s_tready(s_ready),.m_tvalid(b_valid),.m_tdata(b_data),.m_tlast(b_last),.m_tready(b_ready));
  axis_fifo #(.DEPTH(DEPTH)) u_f (.clk(clk),.rst_n(rst_n),.s_tvalid(b_valid),.s_tdata(b_data),.s_tlast(b_last),.s_tready(b_ready),.m_tvalid(c_valid),.m_tdata(c_data),.m_tlast(c_last),.m_tready(c_ready),.occ(occ),.max_occ(max_occ));
  axis_slave u_k (.clk(clk),.rst_n(rst_n),.stall(sink_stall),.s_tvalid(c_valid),.s_tdata(c_data),.s_tlast(c_last),.s_tready(c_ready),.dout(dout),.dout_valid(dout_valid));
  assign dout_last = c_last & dout_valid;
  assign fifo_max_occ = max_occ;
endmodule
