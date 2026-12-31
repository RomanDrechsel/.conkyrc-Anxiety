--- Represents an external program dependency.
--- @class CommandDependency
--- @field Command string Executable name.
--- @field Required? boolean Whether the dependency is required. Defaults to false.
--- @field Description? string Description of the dependency.
--- @field TestCommand? string Optional command to verify functionality.
--- @field Package? string Default package name if different from the executable name.
--- @field Packages? table<string, string> Distribution-specific package names.
--- @field When? fun(): boolean Condition that determines whether the dependency should be checked. Defaults to always.

--- Represents the result of a dependency check.
--- @class DependencyCheckResult
--- @field Success boolean Whether all required dependencies are available.
--- @field Available table<string, boolean> Availability of each checked command.
--- @field Missing string[] Missing commands.
--- @field Failed string[] Commands that failed their functionality test.
--- @field Skipped string[] Commands skipped because their condition was not met.



--- Detects the current Linux distribution and its package manager.
--- @return string distribution Distribution ID.
--- @return string|nil packageManager Package manager identifier.
local function getLinuxDistribution()
    local file = io.open("/etc/os-release", "r")

    if not file then
        return "unknown", nil
    end

    local properties = {}

    for line in file:lines() do
        local key, value = line:match("^([%w_]+)=(.*)$")

        if key and value then
            properties[key] = value:gsub('^"(.*)"$', "%1"):gsub("^'(.*)'$", "%1")
        end
    end

    file:close()

    local packageManagers = {
        arch = "pacman",
        manjaro = "pacman",
        endeavouros = "pacman",
        cachyos = "pacman",
        debian = "apt",
        ubuntu = "apt",
        linuxmint = "apt",
        pop = "apt",
        fedora = "dnf",
        rhel = "dnf",
        centos = "dnf",
        rocky = "dnf",
        almalinux = "dnf",
        opensuse = "zypper",
        ["opensuse-leap"] = "zypper",
        ["opensuse-tumbleweed"] = "zypper",
        suse = "zypper",
        alpine = "apk",
        gentoo = "emerge",
        void = "xbps-install",
        nixos = "nix",
    }

    local distribution = properties.ID or "unknown"

    if packageManagers[distribution] then
        return distribution, packageManagers[distribution]
    end

    for id in (properties.ID_LIKE or ""):gmatch("%S+") do
        if packageManagers[id] then
            return distribution, packageManagers[id]
        end
    end

    return distribution, nil
end

--- Returns the installation command for a package.
--- @param packageManager string|nil Package manager identifier.
--- @param packageName string Package to install.
--- @return string|nil command
local function getPackageInstallCommand(packageManager, packageName)
    local commands = {
        pacman = "sudo pacman -S %s",
        apt = "sudo apt install %s",
        dnf = "sudo dnf install %s",
        zypper = "sudo zypper install %s",
        apk = "sudo apk add %s",
        emerge = "sudo emerge %s",
        ["xbps-install"] = "sudo xbps-install -S %s",
        nix = "nix profile install nixpkgs#%s",
    }

    if not packageManager or not commands[packageManager] then
        return nil
    end

    return string.format(commands[packageManager], packageName)
end

--- Checks the availability and functionality of external program dependencies.
--- Dependencies whose condition evaluates to false are skipped.
--- Missing or non-functional dependencies are reported using Log().
--- @param dependencies CommandDependency[] The dependencies to check.
--- @return DependencyCheckResult result The dependency check result.
function CheckDependencies(dependencies)
    local distribution, packageManager = getLinuxDistribution()

    --- @type DependencyCheckResult
    local result = {
        Success = true,
        Available = {},
        Missing = {},
        Failed = {},
        Skipped = {},
    }

    for _, dependency in ipairs(dependencies) do
        if dependency.When and not dependency.When() then
            result.Skipped[#result.Skipped+1] = dependency.Command
        else
            local command = dependency.Command
            local status = os.execute("command -v '" .. command:gsub("'", "'\\''") .. "' >/dev/null 2>&1")
            local available = status == true or status == 0

            result.Available[command] = available

            if not available then
                result.Missing[#result.Missing+1] = command

                if dependency.Required then
                    result.Success = false
                end

                local packageName = dependency.Package or command

                if dependency.Packages then
                    packageName = dependency.Packages[distribution] or dependency.Packages[packageManager] or packageName
                end

                local installCommand = getPackageInstallCommand(packageManager, packageName)
                local message = (dependency.Required and "Required" or "Optional") .. " dependency missing: " .. command

                if dependency.Description then
                    message = message .. "\n  Description: " .. dependency.Description
                end

                if installCommand then
                    message = message .. "\n  Install using: " .. installCommand
                else
                    message = message .. "\n  Please install package: " .. packageName
                end

                Log(message)
            elseif dependency.TestCommand then
                local testStatus = os.execute("(" .. dependency.TestCommand .. ") >/dev/null 2>&1")
                local success = testStatus == true or testStatus == 0

                if not success then
                    result.Available[command] = false
                    result.Failed[#result.Failed+1] = command

                    if dependency.Required then
                        result.Success = false
                    end

                    Log("Dependency functionality test failed: " .. command .. "\n  Test command: " .. dependency.TestCommand)
                end
            end
        end
    end

    return result
end
