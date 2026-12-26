module synchronizer #(parameter ptr_width=7)(
input [ptr_width-1:0]gptr,
input clk,rst,
output reg [ptr_width-1:0]gptr_synch);

reg [ptr_width-1:0]ff1;

always@(posedge clk)
begin
if(rst)
begin
ff1<='b0;
gptr_synch<='b0;
end
else
begin
ff1<=gptr;
gptr_synch<=ff1;
end
end

endmodule