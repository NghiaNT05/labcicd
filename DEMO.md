# labcicd — end-to-end CI/CD demo

Flow: **provision infra → quick config → run the Jenkins pipeline → tear down.**

The demo app is a **separate repository** at `../demo-app` (it holds the
`Jenkinsfile`). The pipeline checks out that repo, runs its unit tests, deploys
`app.py` to VM2 over SSH, restarts the systemd service, and smoke-tests `/health`.

## 1. Provision the infrastructure

```bash
cp terraform.tfvars.example terraform.tfvars
# set ssh_allowed_cidr = "<your IP>/32"   (curl -s ifconfig.me)

terraform init
terraform apply
terraform output            # note vm1_public_ip, vm2_public_ip, vm2_private_ip
```

## 2. Quick config

Prepare VM2 (deploy target) and VM1 (Jenkins):

```bash
VM1=$(terraform output -raw vm1_public_ip)
VM2=$(terraform output -raw vm2_public_ip)

# VM2: app dir + systemd service
ssh ubuntu@"$VM2" 'APP_PORT=8000 bash -s' < scripts/setup-vm2.sh

# VM1: install Jenkins (takes a few minutes), prints the initial admin password
ssh ubuntu@"$VM1" 'bash -s' < scripts/setup-vm1.sh
```

## 3. Configure Jenkins (one time)

1. Open `http://<VM1_PUBLIC_IP>:8080`, unlock with the printed initial password.
2. Install **suggested plugins**, then add the **SSH Agent** plugin
   (*Manage Jenkins → Plugins*).
3. Add the deploy credential (*Manage Jenkins → Credentials → System → Global*):
   - Kind: **SSH Username with private key**
   - ID: **`vm2-deploy-key`**
   - Username: `ubuntu`
   - Private key: paste the **EC2 key pair private key** (`~/.ssh/id_rsa`) — VM2
     already trusts it via the Terraform `key_pair` module.
     *(For production use a dedicated deploy key instead of the EC2 key.)*
4. Make the **demo-app** repo (`../demo-app`) reachable by Jenkins. Either:
   - Push it to **Forgejo** on VM1 (`http://<VM1_PUBLIC_IP>:3000`) and use that URL, or
   - Point the job at any Git URL (e.g. GitHub) to keep the demo quick.
5. Create a **Pipeline** job:
   - Definition: *Pipeline script from SCM* → Git → your repo URL → script path `Jenkinsfile`.
   - Build the job once so Jenkins reads the parameters, then set:
     - `DEPLOY_HOST` = VM2 **private** IP (`terraform output -raw vm2_private_ip`)
     - `DEPLOY_USER` = `ubuntu`, `APP_PORT` = `8000`

## 4. Run the pipeline

Trigger **Build with Parameters**. Stages: Checkout → Test → Deploy → Smoke test.
On success, open the app:

```
http://<VM2_PUBLIC_IP>:8000
```

You should see "Hello from labcicd" with the build version. Push a change to
`app.py` in the demo-app repo, rebuild, and watch the version update.

## 5. Tear down

```bash
terraform destroy
```

Removes both EC2 instances, the security groups, key pair, and the whole VPC.

---

### Notes

- Jenkins (VM1) reaches VM2 over the shared subnet; SSH (22) is open from VM1's
  security group. The app port (8000) is open to the internet on VM2.
- `python3` ships with Ubuntu 24.04, so the app needs no extra runtime — that is
  what keeps step 2 fast.
- Required Jenkins plugins: Pipeline, Git, SSH Agent.
