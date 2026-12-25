--- German localization strings and date formats.
return {
    Locale = "de_DE.utf8",  --- Locale for the clock widget. [See documentation](https://www.lua.org/manual/5.1/de/manual.html#pdf-os.setlocale) - see 'locale -a' for all supported locales on your system

    ClockWidget_TimeFormat = "%H:%M:%S",  --- Time format for the clock widget. [See documentation](https://de.cppreference.net/c/chrono/strftime.html#Format_string) - not all formatting placeholders are supported.
    ClockWidget_DateFormat = "%A, %x",  --- Date format for the click widget. [See documentation](https://de.cppreference.net/c/chrono/strftime.html#Format_string) - not all formatting placeholders are supported.

    SystemWidget = "SystemWidget",  --- System widget title.
    SystemWidget_Host = "Host / User",  --- Host and user.
    SystemWidget_Uptime = "Uptime",  --- Uptime.
    SystemWidget_Processes = "Prozesse",  --- Processes.

    CPUWidget = "CPU",  --- CPU widget title.
    CPUWidget_NoData = "Keine Daten!",  --- No data message.
    CPUWidget_Loading = "Wird geladen ...",  --- Loading message.

    RAMWidget = "RAM",  --- RAM widget title.
    RAMWidget_Memory = "Speicher",  --- Memory.
    RAMWidget_Swap = "SWAP",  --- Swap.

    GPUWidget_Nvidia = "Nvidia Grafikkarte",  --- Nvidia GPU title.
    GPUWidget_AMD = "AMD Grafikkarte",  --- AMD GPU title.
    GPUWidget_Usage = "Auslastung",  --- Usage.
    GPUWidget_Memory = "Speicher",  --- Memory.
    GPUWidget_Fan = "Lüfter",  --- Fan.
    GPUWidget_Power = "Leistung",  --- Power.

    DiskWidget = "Festplatte",  --- Disk widget title.

    NetworkWidget = "Internet",  --- Network widget title.
    NetworkWidget_ExternalIP = "Externe IP",  --- External IP.
    NetworkWidget_Ping = "Ping",  --- Ping.
    NetworkWidget_NoNetwork = "Kein Internet!",  --- No network message.

    ProcessesWidget = "Prozesse",  --- Processes widget title.
    ProcessesWidget_CPU = "CPU",  --- CPU.
    ProcessesWidget_Name = "Name",  --- Name.
    ProcessesWidget_PID = "PID",  --- PID.
    ProcessesWidget_MEM = "MEM",  --- Memory.
    ProcessesWidget_NoData = "Keine Daten!",  --- No data message.
    ProcessesWidget_Loading = "Wird geladen...",  --- Loading message.

    NA = "N/A",  --- Not available. Used for missing data.

    DataSize_B = "B",  --- Data size unit für bytes
    DataSize_KiB = "KiB",  --- Data size unit für kilobytes
    DataSize_MiB = "MiB",  --- Data size unit für megabytes
    DataSize_GiB = "GiB",  --- Data size unit für gigabytes
    DataSize_TiB = "TiB",  --- Data size unit für terabytes
    DataSize_PiB = "PiB",  --- Data size unit für petabytes

    DecimalSeparator = ",",  --- Decimal separator for numbers.
    ThousandsSeparator = "",  --- Thousands separator for numbers.
}
