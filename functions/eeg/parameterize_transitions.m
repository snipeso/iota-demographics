function [Sigmoids, Models] = parameterize_transitions(Matrix, MatrixRaw, Time, RMSEThreshold, Direction)
arguments
    Matrix
    MatrixRaw
    Time
    RMSEThreshold = inf;
    Direction = '';
end

% output is [Min, Max, Onset, Speed, RMSE, CorrectDirection].
% CorrectDirection is 1/0 for a usable fit in the expected/opposite direction,
% and NaN for missing/rejected fits or when no direction was requested.
% Incorrect-direction fits retain only column 6; timing parameters stay NaN.

Dims = size(Matrix);
ZeroPnt = dsearchn(Time(:), 0);
Npad = numel(Time);
dt = Time(2) - Time(1);

Time_pad = [Time(1)-dt*(Npad:-1:1)'; Time(:); Time(end)+dt*(1:Npad)'];


% TODO: warning that Time has to be in small numbers
% TODO reshape matrix if its a Participant x Time instead of Participant x
% Band x Time.
Sigmoids = nan(Dims(1), Dims(2), 6);
Models = nan(Dims(1), Dims(2), numel(Time));

ReasonableLowerLimits = min(Matrix(:))*2;
ReasonableUpperLimits = max(Matrix(:))*2;
for Dim1 = 1:Dims(1)
    for Dim2 = 1:Dims(2)
        Data = squeeze(Matrix(Dim1, Dim2, :));
        RawData =squeeze(MatrixRaw(Dim1, Dim2, :));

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

        % pad data
        Data_pad = [repmat(StartValue,Npad,1);
            Data(:);
            repmat(EndValue,Npad,1)];


        if all(isnan(Data))
            continue
        end
        try
            [Sigmoid,Stat]= oscip.external.sigm_fit(Time_pad, Data_pad);

            Model = Stat.ypred(Npad+1 : Npad+numel(Data));
            if numel(unique(Model)) == 1
                warning('gave a flat model')
                continue
            end
            residuals = RawData(StartIdx:ZeroPnt+EndIdx-1) - Model(StartIdx:ZeroPnt+EndIdx-1);

            RMSE = sqrt(mean(residuals(:).^2, 'omitnan'));
            if ~all(isfinite(Sigmoid)) || ~all(isfinite(Model)) || ...
                    ~isfinite(RMSE) || RMSE > RMSEThreshold
                continue
            end
        catch
            warning(['couldnt fit sigmoid'])
            continue
        end

        if all(Sigmoid([1,2]) > ReasonableLowerLimits & Sigmoid([1,2]) < ReasonableUpperLimits) &...
                Sigmoid(3)>Time(1) & Sigmoid(3)<Time(end)



            if isempty(Direction)
                Sigmoids(Dim1, Dim2, 1:5) = [Sigmoid, RMSE];
                Models(Dim1, Dim2, :) = Model;
            else
                switch Direction
                    case 'increase'
                        CorrectDirection = Sigmoid(1) < Sigmoid(2);
                    case 'decrease'
                        CorrectDirection = Sigmoid(1) > Sigmoid(2);
                    otherwise
                        error('dont know this direction')
                end
                Sigmoids(Dim1, Dim2, 6) = double(CorrectDirection);
                if CorrectDirection
                    Sigmoids(Dim1, Dim2, 1:5) = [Sigmoid, RMSE];
                    Models(Dim1, Dim2, :) = Model;
                end
            end
        end
    end
end
