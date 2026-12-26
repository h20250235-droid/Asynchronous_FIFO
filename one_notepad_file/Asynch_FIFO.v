////////////////////////////
                                                      //read pointer handler
////////////////////////////

`timescale 1ns / 1ps

module rptr_handler #(PTR_WIDTH=6)(
    input rclk, rst, r_en,
    input [PTR_WIDTH:0] wptr,
    output reg [PTR_WIDTH:0] b_rptr, g_rptr,
    output reg empty
    );
    reg [PTR_WIDTH:0] b_rptr_next;
    reg [PTR_WIDTH:0] g_rptr_next;
    reg wempty;
    always @(*) begin
        b_rptr_next = b_rptr +(r_en & !empty);
        g_rptr_next = (b_rptr_next >> 1)^b_rptr_next;
        wempty = (wptr == g_rptr_next);
    end
    always @(posedge rclk, negedge rst) begin
        if(!rst) begin
            b_rptr <= 0;
            g_rptr <= 0;
        end
        else begin 
            b_rptr <= b_rptr_next;
            g_rptr <= g_rptr_next;
        end
    end
    always @(posedge rclk, negedge rst) begin
        if(!rst) empty <= 0;
        else empty <= wempty ;
    end
endmodule



////////////////////////////
                                                      //write pointer handler
////////////////////////////

`timescale 1ns / 1ps

module wptr_handler #(parameter PTR_WIDTH=6)(
    input wclk, rst, w_en,
    input [PTR_WIDTH:0] r_ptr,
    output reg [PTR_WIDTH:0] b_wptr, g_wptr,
    output reg full
    );
    reg [PTR_WIDTH:0] b_wptr_next, g_wptr_next;
    reg wfull;
  
    always @(posedge wclk, negedge rst) begin
        if(!rst) begin
            b_wptr <= 0;
            g_wptr <= 0;
        end
        else begin
            
            b_wptr <= b_wptr_next;
            g_wptr <= g_wptr_next;
        end
    end
    always @(posedge wclk, negedge rst) begin
        if(!rst) 
            full <= 0;
        else 
            full <= wfull;
    end
    always @(*) begin
        b_wptr_next = b_wptr + (w_en & !full);
        g_wptr_next = (b_wptr_next >> 1) ^ (b_wptr_next);
        wfull = (g_wptr_next == {~r_ptr[PTR_WIDTH:PTR_WIDTH-1], r_ptr[PTR_WIDTH-2:0]});
    end
endmodule

/////////////////////////////////////
                                     synchronizer
/////////////////////////////////////

`timescale 1ns / 1ps

module synchronizer #(parameter WIDTH = 6) (input clk, rstn, [WIDTH:0] din, output reg [WIDTH:0] dout);
reg [WIDTH:0] q1;
always @(posedge clk) begin
    if(!rstn) begin
        q1 <= 0;
        dout <= 0;
    end
    else begin
        q1 <= din;
        dout <= q1;
    end
end
endmodule


/////////////////////////////////////
                                     FIFO_Memory
/////////////////////////////////////

`timescale 1ns / 1ps

module FIFO_Memory #(parameter DEPTH = 64, DATA_WIDTH = 8, PTR_WIDTH = 8)(
    input wclk, w_en, rclk, r_en,
    input [PTR_WIDTH:0] b_wptr, b_rptr,
    input [DATA_WIDTH-1:0] din,
    input full, empty,
    output reg [DATA_WIDTH-1:0] dout
    );
    reg [DATA_WIDTH-1:0] fifo[0:DEPTH-1];
    always @(posedge wclk) begin
        if(w_en && !full) begin
            fifo[b_wptr[PTR_WIDTH-1:0]] <= din;
        end
    end
    always @(posedge rclk) begin
        if(r_en && !empty) 
            dout <= fifo[b_rptr[PTR_WIDTH-1:0]];
        else
            dout <= {DATA_WIDTH{1'b0}};
    end
endmodule

//////////////////////////////////////
                                    Top_module 
//////////////////////////////////////

`timescale 1ns / 1ps

/*`include "synchronizer.v"
`include "wptr_handler.v"
`include "rptr_handler.v"
`include "FIFO_Memory.v"*/

module asynchronous_fifo #(parameter DEPTH=64, DATA_WIDTH=8) (
  input wclk,
  input rclk, rst,
  input w_en, r_en,
  input [DATA_WIDTH-1:0] data_in,
  output wire [DATA_WIDTH-1:0] data_out,
  output wire full, empty
);
  
  localparam PTR_WIDTH = $clog2(DEPTH);
 
  wire [PTR_WIDTH:0] g_wptr_sync, g_rptr_sync;
  wire [PTR_WIDTH:0] b_wptr, b_rptr;
  wire [PTR_WIDTH:0] g_wptr, g_rptr;
  // wire [PTR_WIDTH-1:0] waddr, raddr;

  synchronizer #(PTR_WIDTH) sync_wptr (rclk, rst, g_wptr, g_wptr_sync); //write pointer to read clock domain
  synchronizer #(PTR_WIDTH) sync_rptr (wclk, rst, g_rptr, g_rptr_sync); //read pointer to write clock domain 
  wptr_handler #(PTR_WIDTH) wptr_h(wclk, rst, w_en,g_rptr_sync,b_wptr,g_wptr,full);
  rptr_handler #(PTR_WIDTH) rptr_h(rclk, rst, r_en,g_wptr_sync,b_rptr,g_rptr,empty);
// Explicitly pass parameters and map ports by name to prevent floating 'Z' bits
  FIFO_Memory #(
      .DEPTH(DEPTH),
      .DATA_WIDTH(DATA_WIDTH),
      .PTR_WIDTH(PTR_WIDTH) 
  ) fifom (
      .wclk(wclk), 
      .w_en(w_en), 
      .rclk(rclk), 
      .r_en(r_en),
      .b_wptr(b_wptr), 
      .b_rptr(b_rptr), 
      .din(data_in),
      .full(full),
      .empty(empty), 
      .dout(data_out)
  );
  
endmodule


/////////////////////////////FIFO MEMORY 

//in fifo memory there will be read and write will be done at seprate clock , when read is not happening because empty is high then dout will be 0.
//in fifo memory the pointer parameter you have to take with respect to the global pointer width parameter and when using complete wptr or rptr then no issues but when using only the part of the pointer vector then in fifo_memory[] i have to define completely ]

///////////////////////////////read_pointer_handler 

//in read pointer handler one thing is while converting binary pointer to gray pointer first binary pointer from fifo output will come and increment 1 if empty is not 1 and ren is there that will be the condition for binary_read_pointer next 
//and then that gray read pointer next will also use binary read pointer next and convert it to gray code and rempty will use gray read pointer next and write pointer that we got from synchronizer and do remember to use reset signal also for both b_rptr,g_rptr and for empty condition also 


////////////////////////////////synchronizer 

////////////////////////////////top_module 

//u will not give b_ptr or g_ptr even in top module 



