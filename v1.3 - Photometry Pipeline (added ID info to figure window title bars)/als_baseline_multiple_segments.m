%Apply the smoothing to multiple segments. Output for datapoints not
%included in the segments are nans.
function z = als_baseline_multiple_segments(y, segments,lambda,p,niter,DoPlot)
% INPUT:    y           nx1 column vector of data
%           segments    kx2 array of start & stop indices of segments to smooth
%           lambda      smoothing parameter: e.g. 10^8, 10^9, 10^10, 10^11
%           p           weighing factor of positive data. e.g. p=0.5
%                       just gives symmetric least squares, while p=0.001 suppresses peaks
%           niter       number of iterations
%           DoPlot      plot process?
%
% OUTPUT:   z           nx1 column vector of data
%                       - smoothed data if included in segments
%                       - nan if not included in segments

%Check for column input. If needed transpose to column vector
if size(y,2)>size(y,1)
    y=y';
end

z=nan(size(y));     %initialize output


if DoPlot
    figure('Name','ALS Baseline detection - multiple segments');
    plot(y)
    hold on
end

%Loop over segments
for i_s=1:size(segments,1)
    start=segments(i_s,1);
    stop=segments(i_s,2);
    segdata=y(start:stop)';
    segals=als_baseline(segdata,lambda,p,niter,0); %> parameters hardcoded
    z(start:stop)=segals;
    if DoPlot
        plot(start:stop,segals,'r')
    end
end

if DoPlot
    hold off
end