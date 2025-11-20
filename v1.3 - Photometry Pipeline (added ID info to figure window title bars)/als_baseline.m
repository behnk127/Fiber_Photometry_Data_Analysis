
%Baseline Correction with Asymmetric Least Squares Smoothing as described
%in paper by Paul H. C. Eilers Hans F.M. Boelens.
%Other sources that are relevant:
%https://irfpy.irf.se/projects/ica/_modules/irfpy/ica/baseline.html
%https://www.originlab.com/doc/Origin-Help/PeakAnalyzer-ALSBaseline
%Changes by Chris Krook-Magnuson, last update: 4/13/2023

function z = als_baseline(y, lambda, p, niter, DoPlot)
    % INPUT:    y           nx1 column vector of data
    %           lambda      smoothing parameter: e.g. 10^8, 10^9, 10^10, 10^11
    %           p           weighing factor of positive data. e.g. p=0.5
    %                       just gives symmetric least squares, while p=0.001 suppresses peaks
    %           niter       number of iterations
    %           DoPlot      plot process?
    %
    % OUTPUT:   z           nx1 column vector of data

    %Check for column input. If needed transpose to column vector
    if size(y,2)>size(y,1)
        y=y';
    end

    % Estimate baseline with asymmetric least squares
    m = length(y);
    D = diff(speye(m), 2);
    w = ones(m, 1);

    if DoPlot
        figure('Name','Asymmtric Least Squares detection of Baseline');
        plot(y)
    end
    
    %Loop over all iterations
    for it = 1:niter
        try
            %Try to compute next iteration
            W = spdiags(w, 0, m, m);
            C = chol(W + lambda * D' * D);
            z = C \ (C' \ (w .* y));
            w = p * (y > z) + (1 - p) * (y < z);

            %Optionally update the plot
            if DoPlot
                hold on
                plot(z)
                drawnow
                hold off
            end
        catch
            %Next iteration failed
            disp(['Stops working after #iterations=' num2str(it)])
            return
        end
    end
    
    

    %Optionally update plot
    if DoPlot
        hold on
        plot(z,'r','LineWidth',2)
    end