`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 01.10.2026 18:56:22
// Design Name: 
// Module Name: SobelAccelerator
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////




module SobelAccelerator #(
            parameter int IMG_Width = 1920,
            parameter int IMG_Height =1080,
            parameter int Pixel_Width =8)
           (input logic clk, 
            input logic reset,
            input logic [Pixel_Width-1:0] pixel_in,
            input logic pixel_valid, 
            input logic start, 
            output logic [Pixel_Width-1:0] edge_out, 
            output logic output_valid, 
            output logic done);
logic [$clog2(IMG_Height)-1:0] row;
logic [$clog2(IMG_Width)-1:0] col; 
(* ram_style = "block" *)logic [Pixel_Width-1:0] LineBuffer1 [IMG_Width-1:0];
(* ram_style = "block" *)logic [Pixel_Width-1:0] LineBuffer2 [IMG_Width-1:0]; 
(* ram_style = "block" *)logic [Pixel_Width-1:0] LineBuffer3 [IMG_Width-1:0];


function automatic [12:0] abs(input signed [12:0] value);
    begin
        if (value < 0)
            abs = -value;
        else
            abs = value;
    end
endfunction

always_ff @(posedge clk)
begin
    if(reset)
    begin
        edge_out <= '0;
        output_valid <= '0;
        done <= 1'b0;
        row <= '0;
        col <= '0;
        LineBuffer1 <= '{default:'0};
        LineBuffer2 <= '{default:'0};
        LineBuffer3 <= '{default:'0};

    end
    
    else
    begin
        output_valid <= 1'b0;
        done <= 1'b0;
        if(start && pixel_valid)
        begin
             if(row>=2)
             begin
                if(col!=IMG_Width-1)
                begin
                    LineBuffer3[col] <= pixel_in;                
                end
                if(col>=2)
                begin
                    if(abs(
                            -1*$signed({1'b0,LineBuffer1[col-2]})
                            + $signed({1'b0,LineBuffer1[col]})
                            - 2*$signed({1'b0,LineBuffer2[col-2]})
                            + 2*$signed({1'b0,LineBuffer2[col]})
                            - 1*$signed({1'b0,LineBuffer3[col-2]})
                            + 1*$signed({1'b0,pixel_in})
                        )
                        +
                        abs(
                            -1*$signed({1'b0,LineBuffer1[col-2]})
                            - 2*$signed({1'b0,LineBuffer1[col-1]})
                            - 1*$signed({1'b0,LineBuffer1[col]})
                            + 1*$signed({1'b0,LineBuffer3[col-2]})
                            + 2*$signed({1'b0,LineBuffer3[col-1]})
                            + 1*$signed({1'b0,pixel_in})
                        ) > 12'd255)
                        begin
                        edge_out <= 8'd255;
                        end
                    else
                    begin
                        edge_out <= abs(
                                        -1*$signed({1'b0,LineBuffer1[col-2]})
                                        + $signed({1'b0,LineBuffer1[col]})
                                        - 2*$signed({1'b0,LineBuffer2[col-2]})
                                        + 2*$signed({1'b0,LineBuffer2[col]})
                                        - 1*$signed({1'b0,LineBuffer3[col-2]})
                                        + 1*$signed({1'b0,pixel_in})
                                    )
                                    +
                                    abs(
                                        -1*$signed({1'b0,LineBuffer1[col-2]})
                                        - 2*$signed({1'b0,LineBuffer1[col-1]})
                                        - 1*$signed({1'b0,LineBuffer1[col]})
                                        + 1*$signed({1'b0,LineBuffer3[col-2]})
                                        + 2*$signed({1'b0,LineBuffer3[col-1]})
                                        + 1*$signed({1'b0,pixel_in})
                                    );
                    end
                    output_valid <= 1'b1;
                    LineBuffer1[col-2] <= LineBuffer2[col-2];
                    LineBuffer2[col-2] <= LineBuffer3[col-2];
                    
                end
                
                
                if(col==IMG_Width-1)
                begin
                    LineBuffer1[col-1] <= LineBuffer2[col-1];
                    LineBuffer2[col-1] <= LineBuffer3[col-1];
                    LineBuffer1[col] <= LineBuffer2[col];
                    LineBuffer2[col] <= pixel_in;
                    
                    col <= '0;
                    if(row == IMG_Height-1)
                    begin
                        row <= '0;
                        done <= 1'b1;
                    end
                    else    
                        row <= row + 1'b1;
                end  
                else 
                    col <= col + 1'b1;             
             end
             else if(row==0)
             begin
                LineBuffer1[col] <= pixel_in; 
                if(col==IMG_Width-1)
                begin
                    col <= '0;
                    row <= row + 1'b1;
                end
                else
                    col <= col + 1'b1;
             end
             
             else if(row==1)
             begin
                LineBuffer2[col] <= pixel_in;
                if(col==IMG_Width-1)
                begin
                    col <= '0;   
                    row <= row + 1'b1;
                end
                else
                    col <= col + 1'b1;
             end  
        end
    end
end
endmodule
