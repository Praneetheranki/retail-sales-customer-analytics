# MySQL Local Setup Guide for Windows

This guide prepares a local MySQL environment for the Olist project. It does not install software automatically and does not store passwords or personal Windows paths in the repository.

## 1. What to install

### Recommended version

For this beginner portfolio project, install the latest **MySQL Community Server 8.0 patch release** available in the MySQL Installer for Windows, together with the matching MySQL Workbench 8.0 release. This is the most straightforward compatibility choice for the current SQL scripts: the Workbench documentation says Workbench is developed and tested with MySQL Server 8.0, while it may connect to 8.4 and higher with some features potentially unavailable. [MySQL Workbench documentation](https://dev.mysql.com/doc/workbench/en/)

MySQL 8.4 is also a valid modern server choice if you already use it, but use the compatible Workbench release and test the scripts before relying on it. The SQL uses standard MySQL 8 syntax and `CHECK` constraints.

### Components

Install:

- **MySQL Server Community 8.0** — the database engine that stores and executes SQL.
- **MySQL Workbench Community** — the graphical SQL editor and database-management tool. It is recommended for this project because it makes it easier to open scripts, inspect tables, and view query results.
- **MySQL command-line client** — the `mysql` program used to connect and execute SQL from PowerShell or Command Prompt. Installing MySQL Server provides the standard client programs; verify it after installation.

MySQL Shell, Router, connectors, and sample databases are optional for this project. Do not select commercial components.

MySQL Installer is the normal Windows route for installing and configuring these products. The official installer guide describes the Server, Workbench, and client products. [MySQL Installer Guide](https://dev.mysql.com/doc/mysql-installer/en/)

## 2. Download and install on Windows

1. Open the official [MySQL Installer for Windows](https://dev.mysql.com/downloads/windows/installer/) page.
2. Choose the **Community** installer. Choose the Web installer if the computer will remain online during installation; choose the full/current bundle if an offline installation is needed.
3. Start the installer with administrator permission.
4. Choose **Custom** so you can select only the required products, or choose **Full** if you deliberately want all Community tools. The Installer guide documents both setup types. [Installer setup types](https://dev.mysql.com/doc/mysql-installer/en/mysql-installer-setup.html)
5. Select MySQL Server 8.0 Community and MySQL Workbench Community. Confirm the required prerequisites when prompted, such as Microsoft Visual C++ Redistributable and .NET Framework.
6. Accept the product licenses and let the installer complete. Do not change existing project files during installation.

## 3. Configure the local server

During the MySQL Server configuration wizard:

1. Choose **Standalone MySQL Server**.
2. Choose **Development Computer** for a personal learning machine. This limits the default resource allocation.
3. Keep TCP/IP enabled and use port `3306` unless another local service already uses it.
4. Keep the default authentication method unless your organization requires another method. The project does not require a special authentication plugin.
5. Set a strong unique root password. Do not use a password from this repository or place the password in a SQL file, `.env` file, README, screenshot, or Git commit.
6. Configure MySQL as a Windows service and select the option to start the service automatically.
7. Apply the configuration and finish the wizard.

### Root-password safety

Use root only for initial local setup. For a longer-lived project environment, create a separate local project user with only the permissions needed for this database. Never publish the root password. When a command prompts for a password, type it interactively rather than adding it after `-p` in a command that may be saved in shell history.

## 4. Start and verify MySQL

### Start the server

- Open Windows **Services** (`services.msc`), find the MySQL service, and choose **Start**.
- Alternatively, use MySQL Installer’s dashboard to start or reconfigure the server.
- Workbench can also show the server connection status, but it is not itself the database server.

### Verify the server and client

Open a new PowerShell or Command Prompt window:

```powershell
mysql --version
mysqladmin -u root -p ping
mysql -u root -p -e "SELECT VERSION();"
```

Expected outcomes:

- `mysql --version` prints a MySQL client version.
- `mysqladmin ... ping` reports that the server is alive.
- The `SELECT VERSION()` command prints the connected server version.

If Windows cannot find `mysql`, open a new terminal first. If it still cannot find it, use the MySQL `bin` directory from the installation through its full path or add that directory to the user PATH; do not place a personal path in this repository.

## 5. Understand `LOCAL INFILE`

`LOAD DATA LOCAL INFILE` lets the client read a CSV from the computer running the client and send the contents to the MySQL server. It is used by `sql/02_data_import.sql` so the CSVs can remain in the local project folders.

MySQL requires permission on **both sides**:

- Server: the `local_infile` system variable must permit local loading.
- Client: the client connection must enable local loading.

The official documentation states that `local_infile` is disabled by default in current MySQL releases and that both server and client capability are required. [MySQL `LOCAL INFILE` security guidance](https://dev.mysql.com/doc/refman/8.4/en/load-data-local-security.html) and [server variable reference](https://dev.mysql.com/doc/refman/8.4/en/server-system-variables.html)

### Check the server setting

After connecting in Workbench or the `mysql` client, run:

```sql
SHOW GLOBAL VARIABLES LIKE 'local_infile';
```

If it is `OFF`, enable it temporarily for the import:

```sql
SET GLOBAL local_infile = 1;
```

This may require an account with appropriate administrative permission. If the setting is not permitted at runtime, configure the server through MySQL Installer/server configuration or ask the local administrator. Do not weaken a managed or production server just for this portfolio project.

### Enable the client side

For the command-line client, connect with:

```powershell
mysql --local-infile=1 -u root -p
```

The official client documentation describes `--local-infile=1` and the restricted-directory alternative. [MySQL client options](https://dev.mysql.com/doc/refman/8.4/en/mysql-command-options.html)

In Workbench, open the connection’s settings and enable the connection option for local data loading if your Workbench version exposes it. If Workbench still reports that local loading is disabled, verify the server variable and use the command-line client with `--local-infile=1` for the import.

After the import succeeds, you may disable the server capability again:

```sql
SET GLOBAL local_infile = 0;
```

Only enable it while you trust the scripts and local files being loaded. `LOCAL INFILE` should not be enabled casually on shared or production servers.

## 6. Open the project scripts in Workbench

1. Start MySQL Workbench from the Windows Start menu.
2. Create a local connection using hostname `127.0.0.1`, port `3306`, and the root password chosen during installation.
3. Open `sql/01_database_setup.sql` using **File → Open SQL Script**.
4. Click the lightning-bolt execute button, or press `Ctrl+Shift+Enter` to run the full script. Confirm that the output reports successful creation of `retail_sales_analytics` and its tables.
5. Open `sql/02_data_import.sql`.

## 7. Configure and run the data import

Before executing `sql/02_data_import.sql`, replace every placeholder with a local directory:

```text
<CLEANED_DATA_DIR>
<PROCESSED_DATA_DIR>
```

Use forward slashes in MySQL file paths. For example, if your project is stored somewhere locally, the import statements should point to that project’s `data/cleaned` and `data/processed` folders. Do not commit your personal absolute path to this repository.

The script expects these locations:

- `<CLEANED_DATA_DIR>`: the folder containing the 9 cleaned relational CSV files.
- `<PROCESSED_DATA_DIR>`: the folder containing `olist_geolocation_lookup.csv`.

The script uses UTF-8, quoted comma-separated fields, and Windows CRLF line endings. It loads parent tables before child tables and converts blank optional dates/attributes to SQL `NULL`.

Run the complete import script only after `01_database_setup.sql` succeeds. If Workbench reports `ERROR 3950` or a message that local loading is disabled, check both the server and client settings in Section 5.

## 8. Run data-quality checks

1. Open `sql/04_data_quality_checks.sql` in Workbench.
2. Confirm the active schema is `retail_sales_analytics`.
3. Execute the full script.
4. Review the row-count result, orphan queries, duplicate-key queries, null checks, numeric checks, and timestamp checks.

The expected row counts are:

| Table | Expected rows |
|---|---:|
| `customers` | 99,441 |
| `orders` | 99,441 |
| `order_items` | 112,650 |
| `products` | 32,951 |
| `sellers` | 3,095 |
| `payments` | 103,886 |
| `reviews` | 99,224 |
| `geolocation` | 19,015 |
| `product_category_translation` | 71 |

You can also verify the counts directly:

```sql
USE retail_sales_analytics;
SELECT 'customers' AS table_name, COUNT(*) AS row_count FROM customers
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'sellers', COUNT(*) FROM sellers
UNION ALL SELECT 'payments', COUNT(*) FROM payments
UNION ALL SELECT 'reviews', COUNT(*) FROM reviews
UNION ALL SELECT 'geolocation', COUNT(*) FROM geolocation
UNION ALL SELECT 'product_category_translation', COUNT(*) FROM product_category_translation;
```

Do not expect every validation query to return zero rows: the project intentionally retains timestamp sequence flags, missing optional values, untranslated categories, and unmatched ZIP prefixes. Interpret those results using `documentation/data_cleaning.md` and `documentation/data_validation_after_cleaning.md`.

## 9. Troubleshooting

| Symptom | Check |
|---|---|
| `mysql` is not recognized | Verify the client installation and PATH, then open a new terminal. |
| Cannot connect to `127.0.0.1:3306` | Start the MySQL Windows service and confirm the configured port. |
| Access denied | Re-enter the root password interactively and confirm the username/host. Do not save the password in the script. |
| `ERROR 3950` / local loading disabled | Enable server `local_infile` and client `--local-infile=1`, then reconnect. |
| File not found | Replace both path placeholders with valid local folders and use forward slashes. |
| Incorrect row counts | Stop and inspect the first import error; do not silently rerun partial imports without rerunning `01_database_setup.sql`. |

## Setup checklist

- [ ] MySQL Server installed
- [ ] MySQL Server running
- [ ] MySQL Workbench installed
- [ ] `mysql` client verified
- [ ] `LOCAL INFILE` configured if needed
- [ ] Database created
- [ ] Tables created
- [ ] CSV data imported
- [ ] Data-quality checks executed
- [ ] Row counts verified

