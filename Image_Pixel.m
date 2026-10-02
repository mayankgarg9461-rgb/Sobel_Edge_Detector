clc,clearvars,close all;
img = imread("Pikachu.png");
imshow(img);
ImageSize = size(img);  %It represent height, width, and there are three such matrix for RGB.
ImageClass = class(img); %What type of data stored in it uint8 means unsigned integer of 8bit.
R=double(img(:,:,1));
G=double(img(:,:,2));
B=double(img(:,:,3));
Gray = 0.299*R +0.587*G + 0.114*B;
imagesc(Gray);
disp(Gray);
class(Gray)
min(Gray(:))
max(Gray(:))

class(R)
class(G)
class(B)

%Sobel Image             
%Gray scale image represent brightness and sobel image represent how rapidly brightness changes.
[R,C] = size(Gray);
Edge = zeros(R-2,C-2);
for a=1:R-2
    for b=1:C-2
        window3x3 = Gray(a:a+2, b:b+2);
    SobelXY = [-1 0 1; -2 0 2; -1 0 1];
    SobelTr = SobelXY';
    Gx = 0;
    Gy = 0;
    for i=1:3
        for j=1:3
            Gx = Gx + SobelXY(i,j) * window3x3(i,j);
            Gy = Gy + SobelTr(i,j) * window3x3(i,j);
        end
    end
    Edge(a,b) = abs(Gx)+abs(Gy);
    end
end

figure;
imagesc(Edge);
colormap gray;
colorbar;
title('Sobel Edge Image');


GrayInt = uint8(round(Gray));        % integers 0..255, what the hardware sees

fileID = fopen("C:\Users\mayan\Documents\Image_Processing_Accelerator\Image_Processing_Accelerator.srcs\sim_1\new\pixels.txt",'w');
for i = 1:1080
    for j = 1:1920
        fprintf(fileID, '%d\n', GrayInt(i,j));
    end
end
fclose(fileID);

%Raster scan is a method in which we get the pixels of a row and then next.