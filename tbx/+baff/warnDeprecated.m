function warnDeprecated(oldName,newName)
%WARNDEPRECATED Warn (once per MATLAB session) that a name has been replaced.
%   The warning has the id 'baff:deprecated', so it can be silenced with
%   warning('off','baff:deprecated').
%
%Args:
%   oldName (string): The deprecated name, e.g. "baff.Mass.mass"
%   newName (string): The name to use instead, e.g. "baff.Mass.Mass"
    arguments
        oldName (1,1) string
        newName (1,1) string
    end
    persistent warned
    if isempty(warned)
        warned = strings(1,0);
    end
    if any(warned == oldName)
        return
    end
    warned(end+1) = oldName;
    warning('baff:deprecated','%s has been renamed and will be removed in a future version of BAFF. Use %s instead.',oldName,newName);
end
