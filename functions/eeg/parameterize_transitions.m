function Sigmoids = parameterize_transitions(Matrix, Time, RMSEThreshold)
arguments
    Matrix
    Time
    RMSEThreshold = [];
end

% output is [Min, Max, Onset, Speed, RMSE]

Dims = size(Matrix);
ZeroPnt = dsearchn(Time(:), 0);

% TODO: warning that Time has to be in small numbers
% TODO reshape matrix if its a Participant x Time instead of Participant x
% Band x Time.
Sigmoids = nan(Dims(1), Dims(2), 5);

ReasonableLowerLimits = min(Matrix(:))*2;
ReasonableUpperLimits = max(Matrix(:))*2;
for Dim1 = 1:Dims(1)
    for Dim2 = 1:Dims(2)
        Data = squeeze(Matrix(Dim1, Dim2, :));

        Pre = mean(Data(1:ZeroPnt), 'omitnan');
        Post =mean(Data(ZeroPnt:end), 'omitnan');

        % flatten out the data before and after the transition has hit its
        % extremes; this handles the transition then decreasing again
        if Pre < Post
            [StartValue, StartIdx] = min(Data(1:ZeroPnt));
            [EndValue, EndIdx] = max(Data(ZeroPnt:end));
        else
            [StartValue, StartIdx] = max(Data(1:ZeroPnt));
            [EndValue, EndIdx] = min(Data(ZeroPnt:end));
        end
        Data(1:StartIdx) = StartValue;
        Data(ZeroPnt+EndIdx-1:end) = EndValue;


        if all(isnan(Data))
            continue
        end
        try
            [Sigmoid,Stat]= oscip.external.sigm_fit(Time, Data);

            Model = Stat.ypred;
            if numel(unique(Model)) == 1
                warning('gave a flat model')
                continue
            end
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