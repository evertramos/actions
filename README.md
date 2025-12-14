# EngageLabs Reusable Github Actions 🤖

# Actions 🛠️

## 1. Application Security 🔒
Executes automated security analysis using multiple SAST tools and secret detection.

🔗 **[View complete documentation](./docs/appsec.md)**

## 2. Build Environment File 📋
Builds a `.env` file from a list of environment variable names and GitHub Secrets/Variables.

🔗 **[View complete documentation](./docs/build-env.md)**

---

## Development Standards 📋

We recommend using the **KISS** principle (*Keep It Simple*) to facilitate reading and maintenance of *Actions*.

### Here are some standards used for Actions:
- **Simple workflow** - Do only **one thing** and **do it well**.
- **Abstraction** - Should be abstract, i.e., generic, flexible and reusable, without depending on specific details of any project [1].
- **File names in English** - Facilitates understanding of the Action's meaning (create-manual.yml) [2].
- **Descriptive Steps and Jobs** - **Short names** in English (*name: Create Manual*) [3][4].
- **Standardized variables** - Variables in English and preferably in **uppercase** letters.
- **GITHUB_ENV** - **Uppercase** letters in English.
- **GITHUB_OUTPUT** - **Lowercase** letters in English.
- **Print information** - Whenever possible show all Action data ([*action-info.yml*](./.github/workflows/informacoes-action.yml))


**Notes:**
[1]: Project-specific Action, with exclusive details of the project in question, should preferably be in the folder of the project being called/executed.
[2]: Some common names in the *dev* environment, like *build*, *action*, *deploy*, *tag* and *release*, we kept in English.
[3]: By using a short name, the text will be able to be shown and read during *Action* execution.
[4]: The *Job* definition should be in English, as shown in the example below.

#### 📖 Example:
File: *create-manual.yml*
```yml
name: Create Manual

jobs:
  create-manual:
    name: Create Manual
    runs-on: ubuntu-latest
    outputs:
      manual_name: ${{ steps.create-manual.outputs.manual_name }}

    steps:
      - name: Create Manual
        id: create-manual
        run: |
          # Create manual
          echo "Manual" >> manual.txt
          echo "manual_name=manual.txt" >> $GITHUB_OUTPUT
          echo "MANUAL_NAME=manual.txt" >> $GITHUB_ENV
```
