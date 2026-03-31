function Sigmoids = parameterize_transitions(Matrix, Time, RMSEThreshold)
arguments
    Matrix 
    Time 
    RMSEThreshold = [];
end

Dims = size(Matrix);

% TODO: warning that Time has to be in small numbers
% TODO reshape matrix if its a Participant x Time instead of Participant x
% Band x Time.
Sigmoids = nan(Dims(1), Dims(2), 5);

ReasonableLowerLimits = min(Matrix(:))*2;
ReasonableUpperLimits = max(Matrix(:))*2;
for Dim1 = 1:Dims(1)
    for Dim2 = 1:Dims(2)
        Data = squeeze(Matrix(Dim1, Dim2, :));

        if all(isnan(Data))
            continue
        end
        try
            [Sigmoid,Stat]= oscip.external.sigm_fit(Time, Data);

            Model = Stat.ypred;
            residuals = Data(:) - Model(:);
            RMSE = sqrt(mean(residuals.^2, 'omitnan'));
        catch
            warning(['couldnt fit sigmoid'])
            continue
        end

        if all(Sigmoid([1,2]) > ReasonableLowerLimits & Sigmoid([1,2]) < ReasonableUpperLimits) &...
            Sigmoid(3)>Time(1) & Sigmoid(3)<Time(end)
            if ~isempty(RMSEThreshold) && RMSE < RMSEThreshold
        Sigmoids(Dim1, Dim2, :) = [Sigmoid, RMSE];
            end
        end
    end
end