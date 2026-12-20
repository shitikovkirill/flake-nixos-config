# Headless laptop (lid closed, no display manager): monitor_on/off toggle
# the panel via fb0 blanking since there's no DE to do it, and `battery`
# reads BAT0 without needing to open a session just to check charge.
{ ... }:
{
  environment.shellAliases = {
    monitor_off = "echo 1 | sudo tee /sys/class/graphics/fb0/blank";
    monitor_on = "echo 0 | sudo tee /sys/class/graphics/fb0/blank";
    battery = "cat /sys/class/power_supply/BAT0/capacity; cat /sys/class/power_supply/BAT0/status";
  };
}
