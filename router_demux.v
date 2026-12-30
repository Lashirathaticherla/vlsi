module router_demux (
    input wire   clk,
    input wire  rst_n,
    input wire  pkt_valid,
    input wire [7:0] data_in,
    output reg [7:0] data_out_0,
    output reg [7:0] data_out_1,
    output reg [7:0] data_out_2,
    output reg   err

      

);
   always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        data_out_0 <=8'h00;
        data_out_1 <=8'h00;
        data_out_2 <=8'h00;
        err        <=1'b0;
    end else if (pkt_valid)begin
        err  <=1'b0;
        case (data_in[1:0])
            2'b00: data_out_0 <= data_in;
            2'b01: data_out_1 <= data_in;
            2'b10: data_out_2 <= data_in;
            default: err   <=1'b1;
    endcase    



        
    end
    
   end

endmodule