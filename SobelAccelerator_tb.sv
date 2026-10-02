`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: SobelAccelerator_tb
// Description: Reads pixels from pixels.txt, streams them into SobelAccelerator,
//              and writes every valid output pixel to output.txt.
//////////////////////////////////////////////////////////////////////////////////
module SobelAccelerator_tb;

    // -------------------------------------------------
    // Parameters (must match the image in pixels.txt)
    // -------------------------------------------------
    parameter int IMG_Width   = 1920;
    parameter int IMG_Height  = 1080;
    parameter int Pixel_Width = 8;

    localparam int TOTAL_PIXELS    = IMG_Width * IMG_Height;
    localparam int EXPECTED_OUTPUT = (IMG_Width - 2) * (IMG_Height - 2);

    // Change these paths if needed
    localparam string INPUT_PATH  = "C:/Users/mayan/Documents/Image_Processing_Accelerator/Image_Processing_Accelerator.srcs/sim_1/new/pixels.txt";
    localparam string OUTPUT_PATH = "C:/Users/mayan/Documents/Image_Processing_Accelerator/Image_Processing_Accelerator.srcs/sim_1/new/output.txt";

    // -------------------------------------------------
    // Testbench signals
    // -------------------------------------------------
    logic clk;
    logic reset;
    logic [Pixel_Width-1:0] pixel_in;
    logic pixel_valid;
    logic start;

    logic [Pixel_Width-1:0] edge_out;
    logic output_valid;
    logic done;

    // -------------------------------------------------
    // File variables
    // -------------------------------------------------
    integer input_file;
    integer output_file;
    integer pixel_value;
    integer read_status;
    integer junk;

    integer pixel_count;
    integer output_count;

    // -------------------------------------------------
    // Instantiate DUT
    // -------------------------------------------------
    SobelAccelerator #(
        .IMG_Width(IMG_Width),
        .IMG_Height(IMG_Height),
        .Pixel_Width(Pixel_Width)
    ) dut (
        .clk(clk),
        .reset(reset),
        .pixel_in(pixel_in),
        .pixel_valid(pixel_valid),
        .start(start),
        .edge_out(edge_out),
        .output_valid(output_valid),
        .done(done)
    );

    // -------------------------------------------------
    // Clock generation (10 ns period)
    // -------------------------------------------------
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // -------------------------------------------------
    // Monitor Sobel outputs (sampled at negedge, DUT updates at posedge)
    // -------------------------------------------------
    always @(negedge clk) begin
        if (output_valid && output_file != 0) begin
            $fwrite(output_file, "%0d\n", edge_out);
            output_count = output_count + 1;
        end
    end

    // -------------------------------------------------
    // Watchdog: abort if the simulation runs far too long
    // (4 cycles per pixel is a very generous bound)
    // -------------------------------------------------
    initial begin
        #(10 * (TOTAL_PIXELS * 4 + 1000));
        $display("ERROR: Watchdog timeout - simulation did not finish");
        $finish;
    end

    // -------------------------------------------------
    // Main testbench
    // -------------------------------------------------
    initial begin

        // Initial values
        reset        = 1'b1;
        start        = 1'b0;
        pixel_valid  = 1'b0;
        pixel_in     = '0;
        pixel_count  = 0;
        output_count = 0;

        // Open input file
        input_file = $fopen(INPUT_PATH, "r");
        if (input_file == 0) begin
            $display("ERROR: Could not open pixels.txt");
            $finish;
        end
        $display("SUCCESS: pixels.txt opened successfully");

        // Open output file
        output_file = $fopen(OUTPUT_PATH, "w");
        if (output_file == 0) begin
            $display("ERROR: Could not create output.txt");
            $finish;
        end
        $display("SUCCESS: output.txt opened successfully");

        $display("--------------------------------------");
        $display("Sobel Accelerator Testbench (%0dx%0d)", IMG_Width, IMG_Height);
        $display("--------------------------------------");

        // Hold reset for 2 clocks, release away from the clock edge (at negedge)
        repeat (2) @(posedge clk);
        @(negedge clk);
        reset = 1'b0;
        start = 1'b1;

        // Read and send pixels. Every iteration either consumes input,
        // advances time, or exits, so it can never spin at one timestamp.
        // Stops after exactly one frame (TOTAL_PIXELS), even if the file has more.
        while (pixel_count < TOTAL_PIXELS) begin
            // Leading space skips whitespace/newlines
            read_status = $fscanf(input_file, " %d", pixel_value);

            if (read_status == 1) begin
                @(negedge clk);
                pixel_in    = pixel_value[Pixel_Width-1:0];
                pixel_valid = 1'b1;
                pixel_count = pixel_count + 1;
                if (pixel_count % 512 == 0)
                    $display("[%0t] sent %0d pixels, %0d outputs so far",
                             $time, pixel_count, output_count);
            end
            else if ($feof(input_file)) begin
                break;
            end
            else begin
                // Unparseable character (comma, bracket, BOM...) - skip it
                junk = $fgetc(input_file);
            end
        end

        $display("Finished reading file: %0d pixels sent (expected %0d)",
                 pixel_count, TOTAL_PIXELS);
        if (pixel_count != TOTAL_PIXELS)
            $display("WARNING: pixel count does not match IMG_Width*IMG_Height");

        // Stop sending pixels (the last pixel was sampled at the previous posedge)
        @(negedge clk);
        pixel_valid = 1'b0;
        pixel_in    = '0;
        start       = 1'b0;
        $fclose(input_file);

        // 'done' is a 1-cycle pulse that is already high at this negedge,
        // so wait on its level (not its edge), with a timeout.
        fork
            begin
                wait (done);
            end
            begin
                repeat (10) @(posedge clk);
                $display("WARNING: done was not seen within 10 cycles");
            end
        join_any
        disable fork;

        // Let the output monitor catch the last output
        repeat (2) @(negedge clk);

        $fflush(output_file);
        $fclose(output_file);
        output_file = 0;

        $display("--------------------------------------");
        $display("Testbench finished");
        $display("Pixels sent   = %0d", pixel_count);
        $display("Outputs found = %0d (expected %0d)", output_count, EXPECTED_OUTPUT);
        if (output_count == EXPECTED_OUTPUT)
            $display("RESULT: output count OK");
        else
            $display("RESULT: output count MISMATCH");
        $display("Output file: %s", OUTPUT_PATH);
        $display("--------------------------------------");

        $finish;
    end

endmodule