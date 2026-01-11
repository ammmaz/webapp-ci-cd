// Display current deployment time
document.getElementById('deploy-time').textContent = new Date().toLocaleString();

// Deployment simulation
function showCommitForm() {
    document.getElementById('commit-form').style.display = 'block';
    document.querySelector('.commit-btn').style.display = 'none';
}

function simulateDeploy() {
    const message = document.getElementById('commit-message').value || 'Updated website';
    const statusDiv = document.getElementById('deploy-status');
    
    statusDiv.innerHTML = `
        <div style="background: #fff3cd; color: #856404; padding: 1rem; border-radius: 5px; border: 1px solid #ffeaa7;">
            <i class="fas fa-spinner fa-spin"></i> 
            Starting deployment process...
        </div>
    `;
    
    const steps = [
        "📦 Checking out repository...",
        "🔧 Installing dependencies...",
        "⚙️ Building project...",
        "🔐 Establishing secure connection to EC2...",
        "🚀 Copying files to server...",
        "🔄 Restarting Nginx service...",
        "✅ Verifying deployment..."
    ];
    
    let currentStep = 0;
    const interval = setInterval(() => {
        if (currentStep < steps.length) {
            statusDiv.innerHTML = `
                <div style="background: #e3f2fd; color: #0c5460; padding: 1rem; border-radius: 5px; border: 1px solid #b8daff;">
                    <i class="fas fa-spinner fa-spin"></i> 
                    ${steps[currentStep]}
                </div>
            `;
            currentStep++;
        } else {
            clearInterval(interval);
            statusDiv.innerHTML = `
                <div style="background: #d4edda; color: #155724; padding: 1rem; border-radius: 5px; border: 1px solid #c3e6cb;">
                    <i class="fas fa-check-circle"></i> 
                    🎉 Deployment successful! Website updated with: "${message}"
                    <br><small>Refresh the page to see changes (if any)</small>
                </div>
            `;
            document.getElementById('deploy-time').textContent = new Date().toLocaleString();
        }
    }, 800);
}

// Add animation to steps on scroll
const observerOptions = {
    threshold: 0.2
};

const observer = new IntersectionObserver((entries) => {
    entries.forEach(entry => {
        if (entry.isIntersecting) {
            entry.target.style.animation = 'fadeInUp 0.6s ease forwards';
        }
    });
}, observerOptions);

// Observe all steps
document.querySelectorAll('.step').forEach(step => {
    step.style.opacity = '0';
    observer.observe(step);
});

// Log visit
console.log(`
╔══════════════════════════════════╗
║     CI/CD Pipeline Demo          ║
║     Deployed via GitHub Actions  ║
║     Hosted on AWS EC2            ║
╚══════════════════════════════════╝
`);