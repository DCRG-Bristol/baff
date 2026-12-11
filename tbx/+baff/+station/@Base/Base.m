classdef (Abstract) Base < handle & matlab.mixin.Copyable
    
    properties(SetAccess=immutable)
        N = 1;
    end
    properties(SetAccess=protected)
        Eta (1,:) = 0;
    end
    properties
        EtaDir = [1;0;0];
        StationDir = [0;1;0];
    end

    methods
        function set.EtaDir(obj,val)
            if size(val,1)~=3
                error('EtaDir must have 3 rows');
            end
            switch size(val,2)
                case obj.N
                    obj.EtaDir = val;
                case 1
                    obj.EtaDir = repmat(val,1,obj.N);
                otherwise
                    error('Columns of EtaDir must be equal to one of the number of stations')
            end
        end
        function set.StationDir(obj,val)
            if size(val,1)~=3
                error('StationDir must have 3 rows');
            end
            switch size(val,2)
                case obj.N
                    obj.StationDir = val;
                case 1
                    obj.StationDir = repmat(val,1,obj.N);
                otherwise
                    error('Columns of StationDir must be equal to one of the number of stations')
            end
        end
    end
    
    methods
        function obj = Base(eta)
            arguments
                eta;
            end
            obj.Eta = eta;
            obj.N = length(eta);
        end
    end
    %operator overloading
    methods
        function val = ne(obj1,obj2)
            val = ~(obj1.eq(obj2));
        end
        function obj = and(obj1,obj2)
            obj = [obj1 obj2];
        end
        function obj = plus(obj,val)
            if ~isscalar(val) || ~isnumeric(val)
                error('can only add scalar numeric number to Etas')
            end
            obj = copy(obj); % stations are handles: return a new object rather than changing the operand
            obj.Eta = obj.Eta + val;
        end
        function obj = minus(obj,val)
            if ~isscalar(val) || ~isnumeric(val)
                error('can only minus scalar numeric number to Etas')
            end
            obj = copy(obj); % stations are handles: return a new object rather than changing the operand
            obj.Eta = obj.Eta - val;
        end
        function obj = rdivide(obj,val)
            if ~isscalar(val) || ~isnumeric(val)
                error('can only divide Etas by scalar number')
            end
            obj = copy(obj); % stations are handles: return a new object rather than changing the operand
            obj.Eta = obj.Eta ./ val;
        end
        function obj = mtimes(obj,val)
            if ~isscalar(val) || ~isnumeric(val)
                error('can only times Etas by scalar number')
            end
            obj = copy(obj); % stations are handles: return a new object rather than changing the operand
            obj.Eta = obj.Eta .* val;
        end
    end
    methods(Static)
        setDebugMode(enable);
    end
    %other
    methods
        function val = length(obj)
            %overloads the length operator
            val = obj.N;
        end
        function obj = Normalise(obj,NormEta)
            arguments
                obj
                NormEta = obj.Eta(end)
            end
            obj.Eta = (obj.Eta - obj.Eta(1)) / ((NormEta - obj.Eta(1)));
        end
        function val = InterpolateAtLimit(obj,vals,x,isLower)
            %INTERPOLATEATLIMIT linearly interpolate station values at eta = x (for finding the ends of an integration range)
            %   Unlike interp1 this allows stations at the same eta (a step in the values, e.g. where two bodies were joined).
            %   At a step the value after it is used for a lower limit (isLower = true), the value before it for an upper limit.
            etas = obj.Eta;
            x = min(max(x,etas(1)),etas(end));
            i = find(etas<=x,1,'last');
            j = find(etas>=x,1,'first');
            if etas(i) == etas(j)
                if isLower
                    val = vals(i);
                else
                    val = vals(j);
                end
            else
                val = vals(i) + (vals(j)-vals(i))*(x-etas(i))/(etas(j)-etas(i));
            end
        end
        function X = GetPos(obj,eta)
            % check we have an array of sorted stations
            etas = obj.Eta;
            EtaDirs = obj.EtaDir;

            if ~issorted(etas)
                error('array of stations must be sorted in assending order (of eta)')
            end
            %deal with single length obj
            if isscalar(etas)
                X = EtaDirs.*(eta-etas(1));
                return
            end
            
            delta = [[0;0;0],repmat(etas(2:end)-etas(1:end-1),3,1).*obj.EtaDir(:,1:end-1)];
            pos = cumsum(delta,2);

            % adjust to be zero at zero eta;
            if etas(1)~=0
                pos = pos-repmat(interp1(etas,pos',0,'linear','extrap')',1,numel(etas));
            end
            if isscalar(eta)
                idx = find(etas==eta,1);
                if ~isempty(idx)
                    X = pos(:,idx);
                else
                    ii = find(etas>eta,1);
                    if eta<etas(1)
                        delta = (eta-etas(1))/(etas(2)-etas(1));
                        X = pos(:,1) + (pos(:,2)-pos(:,1))*delta;
                    elseif eta>etas(end)
                        delta = (eta-etas(end-1))/(etas(end)-etas(end-1));
                        X = pos(:,end-1) + (pos(:,end)-pos(:,end-1))*delta;
                    else
                        delta = (eta-etas(ii-1))/(etas(ii)-etas(ii-1));
                        X = pos(:,ii-1) + (pos(:,ii)-pos(:,ii-1))*delta;
                    end
                end
            else
                %fast interp
                bin_idx = discretize(min(max(eta,etas(1)),etas(end)), etas);
                % Calculate fractional indices directly
                eta_low = etas(bin_idx);
                eta_high = etas(bin_idx + 1);
                alpha = (eta - eta_low) ./ (eta_high - eta_low);
                alpha(eta_high==eta_low) = 0.5; % deal with coincident points
                beta = 1-alpha;
                idx_low = bin_idx;
                idx_high = bin_idx + 1;

                X = pos(:, idx_low) .* beta + pos(:, idx_high) .* alpha;
            end
            % deal with extrapolated etas
            idx = eta<etas(1);
            if nnz(idx)>0
                X(:,idx) = obj.EtaDir(:,1).*(eta(idx)-etas(1)) + repmat(pos(:,1),1,nnz(idx));
            end
            idx = eta>etas(end);
            if nnz(idx)>0
                X(:,idx) = obj.EtaDir(:,end).*(eta(idx)-etas(end)) + repmat(pos(:,end),1,nnz(idx));
            end
            if any(isnan(X),"all")
                error("unexpected NaN in interpolation of station positions")
            end
        end
        function [lenLocus,kappa] = GetLocus(obj)
            % gets the length of the locus formed by the stations and returns the 
            % normalised positon of the stations along the locus
            etas = obj.Eta;
            dirs = obj.EtaDir;
            seg_locus_len = (etas(2:end)-etas(1:end-1)).*vecnorm(dirs(:,1:end-1));
            lenLocus = sum(seg_locus_len);
            kappa = [0,cumsum(seg_locus_len)/lenLocus];
            kappa = round(kappa,12);
        end
        function [etas,idx_low,idx_high,alpha] = InterpolateEtas(obj,N,method,PreserveOld)
            %INTERPOLATEETAS get list of etas to interpolate at
            % interpolates in one of three methods depending
            % on "method":
            % "eta": N is an array of etas to interpolate at
            % "linear": N is a scalar of the number of linear distributed
            % points to interpolate at
            % "cosine": same as linear but with cosine distribution
            %
            % the argument PereserveOld will ensure the original Etas are
            % in the output if set to true (default false)
            arguments
                obj
                N
                method string {mustBeMember(method,["eta","linear","cosine"])} = "eta";
                PreserveOld logical = false;
            end
            old_eta = obj.Eta;
            switch method
                case "eta"
                    if max(N)>old_eta(end) || min(N)<old_eta(1)
                        error("N must be between old_eta(1) and old_eta(end)")
                    end
                    etas = N;
                    N = length(etas);
                case "linear"
                    if N <= 2
                        error("if N is scalar it must be greater than 1.")
                    end
                    etas = linspace(old_eta(1),old_eta(end),N);
                case "cosine"
                    if N <= 2
                        error("if N is scalar it must be greater than 1.")
                    end
                    etas = old_eta(1) + (old_eta(end) - old_eta(1)) * sin(linspace(0,pi/2,N));
            end
            if PreserveOld 
                if N < length(old_eta)
                    error("Can't preserve old etas if new points number less than previous number of stations")
                elseif N == length(old_eta)
                    etas = old_eta;
                else
                    idx = nan(1,length(old_eta));
                    idx(1) = 1;
                    for i = 2:length(old_eta)-1
                        [~,ii] = min(abs(etas(2:end-1)-old_eta(i)));
                        ii = ii+1;
                        if ismember(ii,idx)
                            error("can't preserve old etas as 1 of the new etas is closest to 2 of the new etas")
                        end
                        idx(i) = ii;
                    end
                    idx(end) = length(etas);
                    etas(idx) = old_eta;
                end
            end
            % get eta interpolatants
            % Find bin indices
            bin_idx = discretize(etas, old_eta);
            
            % Calculate fractional indices directly
            eta_low = old_eta(bin_idx);
            eta_high = old_eta(bin_idx + 1);
            alpha = (etas - eta_low) ./ (eta_high - eta_low);
            
            % Handle constant segments (avoid NaN from 0/0)
            alpha(eta_high == eta_low) = 0;
            
            % Index arrays for interpolation
            idx_low = bin_idx;
            idx_high = bin_idx + 1;

        end
    end
    % HDF5 reading / writing. Concrete stations describe their storage with Hdf5Props and Hdf5Group
    methods(Static,Abstract)
        props = Hdf5Props();    % Nx2 cell {propertyName, nRows} of the numeric station properties
        grp = Hdf5Group();      % name of the HDF5 group (inside the element) the stations are stored in
    end
    methods
        function WriteExtras(obj,filepath,loc)
            %WriteExtras hook for stations to write non-numeric data (e.g. materials) to the element group
        end
        function ReadExtras(obj,filepath,loc)
            %ReadExtras hook for stations to read non-numeric data (e.g. materials) from the element group
        end
        function ToBaff(obj,filepath,loc)
            %TOBAFF Write the stations to a Baff HDF5 file
            %
            %Args:
            %   filepath (string): Path to file
            %   loc (string): Location of the element the stations belong to
            grp = sprintf('%s/%s',loc,obj.Hdf5Group());
            if obj.N == 0
                h5writeatt(filepath,[grp,'/'],'Qty', 0);
                return
            end
            baff.h5.writeprops(filepath,grp,obj,obj.Hdf5Props());
            h5writeatt(filepath,[grp,'/'],'Qty', obj.N);
            obj.WriteExtras(filepath,loc);
        end
    end
    methods(Static)
        function obj = ReadStations(blank,filepath,loc)
            %ReadStations Build stations from a Baff HDF5 file
            %
            %Args:
            %   blank (function_handle): creates N default stations, e.g. @baff.station.Beam.Blank
            %   filepath (string): Path to file
            %   loc (string): Location of the element the stations belong to
            proto = blank(1);
            grp = sprintf('%s/%s',loc,proto.Hdf5Group());
            Qty = h5readatt(filepath,[grp,'/'],'Qty');
            if Qty == 0
                obj = proto;
                return
            end
            obj = blank(Qty);
            props = obj.Hdf5Props();
            data = baff.h5.readprops(filepath,grp,props);
            for k = 1:size(props,1)
                vals = data.(props{k,1});
                if isempty(vals)
                    continue
                end
                if props{k,2} == 9
                    vals = reshape(vals,3,3,[]);
                end
                obj.(props{k,1}) = vals;
            end
            obj.ReadExtras(filepath,loc);
        end
    end
    methods (Abstract)
        stations = interpolate(obj,etas);
        stations = horzcat(varargin);
        stations = eq(obj1,obj2);
        stations = Duplicate(obj,EtaArray)
    end
end

