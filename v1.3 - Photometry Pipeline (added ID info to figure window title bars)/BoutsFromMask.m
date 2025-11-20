function bouts=BoutsFromMask(mask,minlength)
% INPUT:    mask        n x 1 column vector of 0/1's
%           minlength   minimum length of a bout in order to keep it
%
% OUTPUT:   bouts       k x 2 matrix of start/stop indices of bouts of the 1s
%

    ind=diff([0 ; mask ; 0]);
    boutstarts=find(ind==1);
    boutends=find(ind==-1);

    if ~isempty(boutends)
        bouts=[boutstarts boutends-1];
        tooshort=bouts(:,2)-bouts(:,1)+1<minlength;
        bouts(tooshort,:)=[];
    else
        bouts=[];
    end


end