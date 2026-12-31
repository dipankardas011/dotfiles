```
sudo mkdir -p /etc/opt/chrome/policies/managed
echo '{"BatterySaverModeAvailability": 0}' | sudo tee /etc/opt/chrome/policies/managed/disable_energy_saver.json

```
