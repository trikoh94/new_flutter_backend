from setuptools import setup, find_packages

setup(
    name="ideahub_analytics",
    version="1.0.0",
    packages=find_packages(),
    install_requires=[
        "streamlit==1.32.0",
        "pandas==2.2.0",
        "plotly==5.18.0",
        "numpy==1.26.4",
        "scipy==1.12.0",
        "scikit-learn==1.4.0",
        "tensorflow==2.15.0",
        "firebase-admin==6.4.0",
        "joblib==1.3.2",
    ],
    author="Your Name",
    author_email="your.email@example.com",
    description="IdeaHub Analytics Dashboard",
    long_description=open("README.md").read(),
    long_description_content_type="text/markdown",
    url="https://github.com/yourusername/ideahub_analytics",
    classifiers=[
        "Programming Language :: Python :: 3",
        "License :: OSI Approved :: MIT License",
        "Operating System :: OS Independent",
    ],
    python_requires=">=3.8",
) 