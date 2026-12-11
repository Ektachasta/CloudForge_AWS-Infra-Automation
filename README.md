# 🚀 Create Infrastructure using Terraform  

This project focuses on **creating cloud infrastructure using Terraform** with a real-time example. We will provision a **VPC, deploy two applications** across different **Availability Zones**, and configure a **Load Balancer** to distribute traffic automatically.  

---

## 📌 **Project Overview**  
✅ **Create a Virtual Private Cloud (VPC)** for secure networking.  
✅ **Deploy two applications** across different **Availability Zones** for high availability.  
✅ **Set up an Application Load Balancer (ALB)** to distribute traffic between the instances.  

---

## 🏗 **Infrastructure Architecture**  
The following AWS resources will be provisioned using Terraform:  

- **VPC** – A Virtual Private Cloud to isolate resources.  
- **Subnets** – Two public subnets (ALB, NAT gateway) and two private subnets (web servers) across two Availability Zones.  
- **NAT Gateway** – Outbound-only internet access for the private instances (package installs, SSM).  
- **EC2 Instances** – Two application instances in private subnets with no public IPs.  
- **Security Groups** – Internet → ALB on port 80 only; ALB → web servers on port 80 only. No SSH ingress.  
- **IAM Instance Profile** – `AmazonSSMManagedInstanceCore`, so shell access uses SSM Session Manager instead of SSH.  
- **Application Load Balancer (ALB)** – Automatically distributes traffic across instances.  
- **Target Groups & Health Checks** – Ensure traffic is routed only to healthy instances.  

---

## 🛠 **Terraform Configuration**  
### **1️⃣ Initialize Terraform**  
Run the following command to initialize Terraform and download necessary providers:  
```sh
terraform init
```

### **2️⃣ Plan the Infrastructure**  
To see the execution plan before applying changes:  
```sh
terraform plan
```

### **3️⃣ Implement Terraform Formatting & Validation  
Before applying your changes, always check for syntax errors and proper formatting:  

```sh
terraform fmt       # Auto-formats Terraform code  
terraform validate  # Validates Terraform configuration  
```

### **4️⃣ Deploy the Infrastructure**  
Apply the Terraform configuration to provision AWS resources:  
```sh
terraform apply -auto-approve
```
### **5️⃣ Destroy the infrastructure**
Destroying infrastructure when no longer needed using: 
```sh
terraform destroy -auto-approve
```

## 🔄 **Infrastructure Diagram**  

```txt
                         Internet
                            │  HTTP :80
                ┌───────────▼───────────┐
                │ Application Load      │  alb-sg: 80 from 0.0.0.0/0
                │ Balancer (public)     │
                └─────┬───────────┬─────┘
   VPC 10.0.0.0/16    │           │
 ┌────────────────────┼───────────┼──────────────────────┐
 │ Public 10.0.0.0/24 │           │ Public 10.0.1.0/24   │
 │ (ap-south-1a)      │           │ (ap-south-1b)        │
 │   NAT Gateway ◄────┼───┐   ┌───┼─── (outbound only)   │
 │────────────────────┼───┼───┼───┼──────────────────────│
 │ Private 10.0.10.0/24   │   │   Private 10.0.11.0/24   │
 │ ┌───────────────┐      │   │      ┌───────────────┐   │
 │ │ EC2 web 1     │──────┘   └──────│ EC2 web 2     │   │
 │ │ no public IP  │                 │ no public IP  │   │
 │ └───────────────┘                 └───────────────┘   │
 │  web-sg: 80 from alb-sg only · no SSH · SSM access    │
 └───────────────────────────────────────────────────────┘
```

### **Explanation of Components:**
- **VPC (10.0.0.0/16):** A virtual network for all AWS resources.
- **Public Subnets (AZ-1 & AZ-2):** Host only the internet-facing ALB and the NAT gateway.
- **Private Subnets (AZ-1 & AZ-2):** Host the two web servers, which have no public IP addresses.
- **NAT Gateway:** Lets the private instances reach the internet outbound (apt, SSM) without being reachable inbound. A single NAT keeps lab cost down; production would use one per AZ.
- **Application Load Balancer (ALB):** The only public entry point; distributes traffic between the EC2 instances.

### 🔒 **Security Design**
- Web servers accept HTTP **only from the ALB's security group**, not from the internet.
- **No port 22** is open anywhere. Shell access uses **SSM Session Manager** through an IAM instance profile:
  ```sh
  aws ssm start-session --target <instance-id>
  ```
- Instances sit in private subnets, so they cannot be reached directly even if a rule were misconfigured.

> 💰 **Cost note:** the NAT gateway is billed hourly plus per GB. Run `terraform destroy` when you are done.

---

## 🔍 Sample Webpages Hosted on EC2

Here are screenshots of the webpages hosted using the EC2 instance:

### 🌐 Webpage Screenshot 1
![Screenshot (78)](https://github.com/user-attachments/assets/2de8eb35-5e3e-4cfd-bd39-f2e76fbba637)

### 🌐 Webpage Screenshot 2
![Screenshot (84)](https://github.com/user-attachments/assets/36f08712-66ac-44fe-8452-85c3f15ea49e)

---

## 🔧 Troubleshooting & Common Issues  

### ❌ Issue: Terraform provider errors?  
**🛠 Fix:** Run the following command to update provider plugins:  
```sh
terraform init -upgrade
```
### ❌ Issue: Load Balancer not routing traffic?  
**🛠 Fix:** Ensure that health checks are properly configured in the Load Balancer settings.  

### ❌ Issue: SSH access denied?  
**🛠 Fix:** Verify that your Security Group rules allow inbound SSH (port 22).  
---

## 🎯 Key Takeaways  

✅ **Automating cloud infrastructure deployment** using **Terraform** for consistency and scalability.  
✅ **Deploying applications across multiple Availability Zones** to ensure **fault tolerance and high availability**.  
✅ **Implementing Load Balancing** to efficiently distribute traffic and improve **performance & reliability**.  
✅ **Enhancing security** by properly configuring **Security Groups, IAM roles, and VPC networking**.  
✅ **Utilizing Terraform state management** to track infrastructure changes and enable collaboration.  
✅ **Following Infrastructure as Code (IaC) best practices**, including **modules, variables, and version control**.  
✅ **Debugging Terraform issues** and resolving provider-related errors to ensure smooth deployments.  

 ---

 ## 📚 Further Learning  

📖 [**Official Terraform Documentation**](https://developer.hashicorp.com/terraform/docs) → Learn Terraform concepts, commands, and best practices.  
📖 [**AWS Infrastructure Best Practices**](https://aws.amazon.com/architecture/well-architected/) → Follow AWS Well-Architected Framework guidelines for building scalable and secure infrastructure.  
📖 [**Terraform Modules Guide**](https://registry.terraform.io/) → Explore reusable Terraform modules for efficient infrastructure management.  

---

🌟 **Keep Building, Keep Learning!** 🌟  

Cloud infrastructure is the backbone of modern applications, and **Terraform empowers you** to manage it efficiently. 🚀  
Every command you run, every resource you provision, and every challenge you overcome **takes you one step closer** to mastering DevOps & Cloud Engineering!  

🔹 **Start small, experiment, and break things—because that’s how you learn!**  
🔹 **Infrastructure as Code (IaC) is the future—embrace it, automate it, and scale with confidence.**  
🔹 **Remember: Every expert was once a beginner. Your journey starts now!**  

💡 **Let’s build, innovate, and share knowledge with the tech community!**  

🚀 **The cloud is limitless—so is your potential!**  
---
