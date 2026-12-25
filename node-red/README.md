# Node-RED Dashboard

The user interface is built using the **Node-RED Dashboard V2** add‑on by **@flowfuse**.

To set up the dashboard after Node-RED is running, follow these steps:

1. **Access the Node-RED editor** at `https://<rpi_ip_address>:1881` (or `http://<rpi_ip_address>:1880`), 
   replacing `<rpi_ip_address>` with your Raspberry Pi’s IP address.

2. Open the **menu** (☰ in the top‑right corner), select **Manage Palette**, and install the `@flowfuse/node-red-dashboard` add‑on.

3. Go to **Import** in the menu and import the file `node-red/flows.json`.
   Alternatively copy this file to `/data/home/nodered/.node-red` then restart the Node-RED service:

    ```bash
    cp /data/nastia-server/node-red/flows.json /data/home/nodered/.node-red/
    svc -t /service/node-red-venus/
    ```

4. Select **Manage Palette** in the menu, click on **Environment** and ensure that the following environment variables have the correct values (leave default if not sure):
   - `system-settings-file`: Absolute path to the system settings storage file
   - `fridge-gpio-pin`: RPi GPIO pin for controlling the fridge D+ (ignition) signal
   - `fridge-serial-device`: Absolute path of the serial device for sending commands to the fridge
   - `fridge-serial-baud`: Serial connection baud rate

5. Open the dashboard in a browser at `https://<rpi_ip_address>:1881/dashboard`
   (or `http://<rpi_ip_address>:1880/dashboard`).

> **Note:** The dashboard can also be accessed through the **VRM portal** under the **Venus OS Large** menu:
> [https://vrm.victronenergy.com](https://vrm.victronenergy.com)

> **Tip:** On iOS devices, you can add the dashboard URL to your home screen.
> Launching it from the home screen hides Safari’s address bar and navigation buttons, making it feel like a native app.


## Truma Combi Control

The **Truma Combi** dashboard is available under the **Heating** tab.
It communicates with the heater via the **inetbox2mqtt** service described here:
[https://github.com/microfarad-de/inetbox2mqtt](https://github.com/microfarad-de/inetbox2mqtt)

The dashboard resembles the original Truma iNet System app, as shown below:

![Truma Combi Dashboard](../doc/dashboard-1.png)


## Fridge Control Dashboard

The **Fridge** tab provides controls for the **Fridge Controller Arduino project** described here:
[https://github.com/microfarad-de/fridge-controller](https://github.com/microfarad-de/fridge-controller)

![Fridge Control Dashboard](../doc/dashboard-2.png)


## Additional Dashboards

Several other dashboards are available:

- **Dashboard** – Key system parameters at a glance
- **Energy** – Battery, solar charge controller, and propane tank information
- **Environment** – Data from various temperature, humidity, and air pressure sensors
- **Alerts** – Displays a list of active system alerts
- **Settings** – Advanced fridge control options, temperature offsets, and alarm thresholds

![Dashboard Tabs](../doc/dashboard-3.png)
![Overview Dashboard](../doc/dashboard-4.png)
![Overview Dashboard](../doc/dashboard-5.png)
![Energy Dashboard](../doc/dashboard-6.png)
![Environment Dashboard](../doc/dashboard-7.png)
![Alerts Dashboard](../doc/dashboard-8.png)
![Settings Dashboard](../doc/dashboard-9.png)
