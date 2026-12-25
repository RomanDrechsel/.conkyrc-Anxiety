--- English localization strings and date formats.
return {
    Locale = "en_US.utf8",  --- Locale for the clock widget. [See documentation](https://www.lua.org/manual/5.4/manual.html#pdf-os.setlocale) - see 'locale -a' for all supported locales on your system

    ClockWidget_TimeFormat = "%I:%M:%S%p",  --- Time format for clock widget. [See documentation](https://cppreference.net/c/chrono/strftime.html#Format_string) - not all formatting placeholders are supported.
    ClockWidget_DateFormat = "%A, %B %d. %Y",  --- Date format for click widget. [See documentation](https://cppreference.net/c/chrono/strftime.html#Format_string) - not all formatting placeholders are supported.

    SystemWidget = "System",  --- System widget title.
    SystemWidget_Host = "Host / User",  --- Host / User.
    SystemWidget_Uptime = "Uptime",  --- Uptime.
    SystemWidget_Processes = "Processes",  --- Processes.

    CPUWidget = "CPU",  --- CPU widget title.
    CPUWidget_NoData = "No data!",  --- No data message.
    CPUWidget_Loading = "Loading ...",  --- Loading message.

    RAMWidget = "RAM",  --- RAM widget title.
    RAMWidget_Memory = "Memory",  --- Memory.
    RAMWidget_Swap = "SWAP",  --- Swap.

    GPUWidget_Nvidia = "Nvidia Graphics card",  --- Nvidia graphics card.
    GPUWidget_AMD = "AMD Graphics card",  --- AMD graphics card.
    GPUWidget_Usage = "Usage",  --- Usage.
    GPUWidget_Memory = "Memory",  --- Memory.
    GPUWidget_Fan = "Fan",  --- Fan.
    GPUWidget_Power = "Power",  --- Power.

    DiskWidget = "Hard disk",  --- Disk widget title.

    NetworkWidget = "Network",  --- Network widget title.
    NetworkWidget_ExternalIP = "External IP",  --- External IP.
    NetworkWidget_Ping = "Ping",  --- Ping.
    NetworkWidget_NoNetwork = "No internet!",  --- No network message.

    ProcessesWidget = "Processes",  --- Processes Widget title.
    ProcessesWidget_CPU = "CPU",  --- CPU.
    ProcessesWidget_Name = "Name",  --- Name.
    ProcessesWidget_PID = "PID",  --- PID.
    ProcessesWidget_MEM = "MEM",  --- MEM.
    ProcessesWidget_NoData = "No data!",  --- No data message.
    ProcessesWidget_Loading = "Loading ...",  --- Loading message.

    NA = "N/A",  --- Not available.

    DataSize_B = "B",  --- Data size unit für bytes
    DataSize_KiB = "KiB",  --- Data size unit für kilobytes
    DataSize_MiB = "MiB",  --- Data size unit für megabytes
    DataSize_GiB = "GiB",  --- Data size unit für gigabytes
    DataSize_TiB = "TiB",  --- Data size unit für terabytes
    DataSize_PiB = "PiB",  --- Data size unit für petabytes

    DecimalSeparator = ".",  --- Decimal separator for numbers.
    ThousandsSeparator = ",",  --- Thousands separator for numbers.
}
