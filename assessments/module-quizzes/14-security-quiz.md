# Module 14: Linux Security & Hardening - Quiz

**Time Limit**: 20 minutes  
**Passing Score**: 70% (21/30 correct)

---

## Section 1: Security Fundamentals (6 questions)

### Question 1
What principle limits user access to only what they need?

A) Maximum privilege  
B) Least privilege  
C) Minimum access  
D) Need-to-know  

**Answer**: B

### Question 2
What are the three security goals (CIA triad)?

A) Confidentiality, Integrity, Availability  
B) Control, Integration, Access  
C) Certification, Implementation, Audit  
D) Configuration, Installation, Authentication  

**Answer**: A

### Question 3
What is defense in depth?

A) Deep security analysis  
B) Multiple layers of security controls  
C) Detailed security policy  
D) In-depth security training  

**Answer**: B

### Question 4
What does authentication verify?

A) What you can do  
B) Where you are  
C) Who you are  
D) What you know  

**Answer**: C

### Question 5
What is authorization?

A) Verifying identity  
B) Granting access rights  
C) Logging actions  
D) Encrypting data  

**Answer**: B

### Question 6
What is the purpose of auditing?

A) Finding bugs  
B) Tracking security events  
C) Fixing vulnerabilities  
D) Testing security  

**Answer**: B

---

## Section 2: SELinux (6 questions)

### Question 7
What does SELinux stand for?

A) Secure Enhanced Linux  
B) Security-Enhanced Linux  
C) System Enhanced Linux  
D) Standard Enhanced Linux  

**Answer**: B

### Question 8
What are the SELinux modes?

A) On, Off  
B) Enforcing, Permissive, Disabled  
C) Strict, Moderate, Relaxed  
D) High, Medium, Low  

**Answer**: B

### Question 9
How do you check current SELinux mode?

A) `selinux status`  
B) `sestatus`  
C) `getenforce`  
D) Both B and C  

**Answer**: D

### Question 10
What is an SELinux context?

A) user:role:type:level  
B) username:groupname:permissions  
C) Security level  
D) File permissions  

**Answer**: A

### Question 11
How do you view file SELinux context?

A) `ls -Z`  
B) `ls -l`  
C) `getcontext`  
D) `secontext`  

**Answer**: A

### Question 12
What does an AVC denial indicate?

A) SELinux blocked an action  
B) Application crashed  
C) Virus detected  
D) Authentication failed  

**Answer**: A

---

## Section 3: Firewall and Network Security (6 questions)

### Question 13
What is the modern Linux firewall framework?

A) iptables  
B) nftables  
C) firewalld  
D) All of the above  

**Answer**: D

### Question 14
What does a stateful firewall do?

A) Tracks connection state  
B) Never changes  
C) Fixed rules  
D) Static configuration  

**Answer**: A

### Question 15
Default policy should be?

A) Accept all, deny specific  
B) Deny all, allow specific  
C) Allow everything  
D) Deny everything  

**Answer**: B

### Question 16
What is fail2ban used for?

A) Testing failures  
B) Blocking brute force attacks  
C) System failure recovery  
D) Backup system  

**Answer**: B

### Question 17
How does fail2ban work?

A) Monitors logs, blocks IPs with repeated failures  
B) Tests passwords  
C) Backs up on failure  
D) Fails safely  

**Answer**: A

### Question 18
What is port knocking?

A) Testing ports  
B) Sequence of port connections to open access  
C) Closing ports  
D) Scanning ports  

**Answer**: B

---

## Section 4: Encryption and PKI (6 questions)

### Question 19
What is symmetric encryption?

A) Two different keys  
B) Same key for encrypt and decrypt  
C) Asymmetric  
D) Public key encryption  

**Answer**: B

### Question 20
What is asymmetric encryption?

A) Same key for both  
B) Public and private key pair  
C) No keys needed  
D) Symmetric  

**Answer**: B

### Question 21
What does SSH use for encryption?

A) Only symmetric  
B) Only asymmetric  
C) Both symmetric and asymmetric  
D) No encryption  

**Answer**: C

### Question 22
What is a digital signature?

A) Electronic signature  
B) Cryptographic verification of authenticity  
C) Password  
D) Username  

**Answer**: B

### Question 23
What does TLS/SSL provide?

A) Encrypted communication  
B) Authentication  
C) Data integrity  
D) All of the above  

**Answer**: D

### Question 24
How do you generate SSH key pair?

A) `ssh-keygen`  
B) `genkey`  
C) `sshkey`  
D) `keygen`  

**Answer**: A

---

## Section 5: Security Best Practices (6 questions)

### Question 25
How should you configure SSH for security?

A) Disable root login  
B) Use key authentication  
C) Change default port  
D) All of the above  

**Answer**: D

### Question 26
What is the principle of least privilege?

A) Give users maximum access  
B) Give users minimum access needed  
C) No privileges  
D) Equal privileges  

**Answer**: B

### Question 27
What should you do with unused services?

A) Leave running  
B) Monitor them  
C) Disable/remove them  
D) Restart them  

**Answer**: C

### Question 28
What is auditd used for?

A) Financial audits  
B) System call auditing  
C) Code audits  
D) Performance auditing  

**Answer**: B

### Question 29
What is AIDE?

A) Administrator tool  
B) Advanced Intrusion Detection Environment  
C) Automated IDE  
D) Application Interface  

**Answer**: B

### Question 30
What is the purpose of security updates?

A) Add features  
B) Fix vulnerabilities  
C) Improve performance  
D) Change interface  

**Answer**: B

---

## Scoring Guide

- **27-30 (90-100%)**: Excellent security knowledge
- **24-26 (80-89%)**: Good understanding
- **21-23 (70-79%)**: Pass, review weak areas
- **Below 21**: Review Module 14 thoroughly

## Areas to Review

- **Fundamentals**: CIA triad, authentication, authorization
- **SELinux**: Modes, contexts, policies, AVC denials
- **Firewalls**: iptables, nftables, firewalld, fail2ban
- **Encryption**: Symmetric, asymmetric, SSH, TLS
- **Best practices**: Hardening, auditing, intrusion detection

---

**Next Steps**: Practice SELinux and firewall configuration before Module 15
