`timescale 1ns/1ps

module rptr_handler #(parameter ptr_width=7)(
input rclk,ren,rst,
input [ptr_width-1:0]wptr,
output reg [ptr_width-1:0]brptr,grptr,
output reg empty);

reg [ptr_width-1:0]brptr_next,grptr_next;
reg rempty;

always@(*)
begin
brptr_next=brptr+'b1;
grptr_next=(brptr>>1)^brptr;
rempty=(wptr==grptr);
end


always@(posedge rclk)
begin
brptr<=brptr_next;
grptr<=grptr_next;
empty<=rempty;
end

endmodule
