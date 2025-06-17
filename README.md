# IdeaHub Analytics Dashboard

## Data Lifecycle Documentation

### 1. Data Sources
- **Primary Source**: Firebase Realtime Database
  - User events data
  - Project data
  - Portfolio data
- **Data Access**: 
  - Firebase Authentication required
  - Read-only access for analytics purposes
  - Data collection permissions granted through Firebase security rules

### 2. Data Ingestion (Collection)
- **Collection Methods**:
  - Real-time streaming through Firebase listeners
  - Batch processing for historical data
  - Sample data generation for testing and demonstration
- **Implementation**:
  - `DataCollector` class handles all data collection
  - Automatic fallback to sample data if Firebase connection fails
  - Data validation during collection

### 3. Data Storage
- **Storage Architecture**:
  - Firebase Realtime Database for primary storage
  - Local caching for performance optimization
  - Temporary storage for analysis results
- **Data Schema**:
  - Events Collection:
    - timestamp: DateTime
    - user_id: String
    - event_type: String
    - session_duration: Integer
    - idea_complexity: Integer
    - user_experience: Integer
    - interaction_count: Integer
  - Projects Collection:
    - project_id: String
    - user_id: String
    - created_at: DateTime
    - completion_status: String
    - project_duration: Integer
    - team_size: Integer
    - complexity_score: Integer
    - milestone_count: Integer
  - Portfolios Collection:
    - portfolio_id: String
    - user_id: String
    - created_at: DateTime
    - type: String
    - is_shared: Boolean
    - view_count: Integer
    - like_count: Integer
    - comment_count: Integer
    - last_updated: DateTime

### 4. Data Processing
- **ETL Process**:
  1. Extract: Data collection from Firebase
  2. Transform: 
     - Data cleaning and validation
     - Feature engineering
     - Time series sequence creation
     - Data normalization
  3. Load: Processed data storage for analysis
- **Processing Steps**:
  - Data quality checks
  - Missing value handling
  - Data type conversion
  - Feature scaling
  - Time series preprocessing

### 5. Data Analytics
- **Analytics Types**:
  1. Descriptive Analytics:
     - KPI metrics
     - User activity patterns
     - Conversion funnel analysis
     - Portfolio type distribution
  2. Diagnostic Analytics:
     - User behavior patterns
     - Correlation analysis
     - Time series decomposition
  3. Predictive Analytics:
     - LSTM-based time series forecasting
     - User conversion prediction
     - Engagement level prediction
  4. Prescriptive Analytics:
     - User segmentation
     - Growth trend analysis
     - Performance optimization recommendations

### 6. Data Presentation & Consumption
- **Dashboard Components**:
  1. Overview Tab:
     - Key Performance Indicators
     - Conversion Funnel
     - Activity Analysis
  2. Mathematical Analysis Tab:
     - Probability Analysis
     - Time Series Analysis
     - Correlation Analysis
  3. User Behavior Tab:
     - User Journey Analysis
     - User Segments
     - Behavior Patterns
  4. Growth Metrics Tab:
     - Growth Indicators
     - Engagement Metrics
     - Conversion Trends
  5. Machine Learning Tab:
     - User Clustering
     - Conversion Prediction
     - Engagement Prediction
     - Time Series Forecasting

### 7. Data Lifecycle Reflection
- **Challenges & Learnings**:
  1. Data Collection:
     - Real-time data synchronization challenges
     - Handling connection failures gracefully
  2. Data Processing:
     - Optimizing processing for large datasets
     - Balancing real-time and batch processing
  3. Analytics:
     - Model accuracy improvements
     - Feature engineering optimization
  4. Presentation:
     - Dashboard performance optimization
     - User experience improvements

- **Future Improvements**:
  1. Data Preservation:
     - Implement data archiving strategy
     - Set up automated backup system
  2. Data Sharing:
     - Create API endpoints for data access
     - Implement data export functionality
  3. Data Reuse:
     - Develop reusable analysis components
     - Create template dashboards
     - Build analysis pipeline automation

## Technical Requirements
- Python 3.8+
- Streamlit
- Firebase Admin SDK
- Pandas
- NumPy
- Scikit-learn
- TensorFlow
- Plotly

## Setup Instructions
1. Install required packages:
   ```bash
   pip install -r requirements.txt
   ```
2. Configure Firebase credentials
3. Run the dashboard:
   ```bash
   streamlit run analytics/src/dashboard.py
   ```

## Contributing
Please read CONTRIBUTING.md for details on our code of conduct and the process for submitting pull requests.

## License
This project is licensed under the MIT License - see the LICENSE.md file for details
