%% view_sobel_output.m
% Builds an image from output.txt (SobelAccelerator testbench output) and
% compares it with a MATLAB golden Sobel model computed from pixels.txt.

clear; clc; close all;

%%---- Settings (must match the testbench) ----
IMG_W = 1920;   % width  = number of COLUMNS (size(img,2) in MATLAB)
IMG_H = 1080;   % height = number of ROWS    (size(img,1) in MATLAB)
% Do not swap these: a swapped W/H gives a tall, striped, scrambled image.

folder      = 'C:/Users/mayan/Documents/Image_Processing_Accelerator/Image_Processing_Accelerator.srcs/sim_1/new';
pixels_file = fullfile(folder, 'pixels.txt');
output_file = fullfile(folder, 'output.txt');

OUT_W = IMG_W - 2;
OUT_H = IMG_H - 2;

%%---- Read input image (streamed row by row) ----
pix = load(pixels_file);
pix = pix(:);
if numel(pix) < IMG_W*IMG_H
    error('pixels.txt has %d values, expected %d', numel(pix), IMG_W*IMG_H);
end
pix = pix(1:IMG_W*IMG_H);
in_img = reshape(pix, IMG_W, IMG_H).';      % transpose: file is row-major

%%---- Read DUT output ----
out = load(output_file);
out = out(:);
fprintf('Output values found: %d (expected %d)\n', numel(out), OUT_W*OUT_H);
if numel(out) ~= OUT_W*OUT_H
    error('Output count mismatch - cannot reshape to %dx%d', OUT_H, OUT_W);
end
dut_img = reshape(out, OUT_W, OUT_H).';     % row-major -> MATLAB matrix

%%---- Golden Sobel model: |Gx| + |Gy|, clamped to 255 ----
Kx = [-1 0 1; -2 0 2; -1 0 1];
Ky = [-1 -2 -1; 0 0 0; 1 2 1];
gx = filter2(Kx, double(in_img), 'valid');  % correlation, 62x62
gy = filter2(Ky, double(in_img), 'valid');
gold_img = min(abs(gx) + abs(gy), 255);

%%---- Compare ----
diff_img   = abs(double(dut_img) - gold_img);
num_wrong  = nnz(diff_img);
fprintf('Mismatching pixels: %d of %d\n', num_wrong, numel(diff_img));
if num_wrong == 0
    disp('RESULT: DUT output matches the golden model exactly.');
else
    [r, c] = find(diff_img, 1);
    fprintf('First mismatch at row %d, col %d: DUT = %d, golden = %d\n', ...
            r, c, dut_img(r, c), gold_img(r, c));
end

%%---- Show ----
figure('Name', 'Sobel results', 'Position', [100 100 1200 350]);

subplot(1,4,1); imshow(uint8(in_img), []);   title('Input');
subplot(1,4,2); imshow(uint8(dut_img), []);  title('DUT output');
subplot(1,4,3); imshow(uint8(gold_img), []); title('MATLAB golden');
subplot(1,4,4); imshow(diff_img, []);        title('Difference');

% Save the DUT result as an image file
imwrite(uint8(dut_img), fullfile(folder, 'sobel_dut_output.png'));
disp('Saved sobel_dut_output.png');