# complete_app_postgresql.py
import streamlit as st
import pandas as pd
import plotly.express as px
from sqlalchemy import create_engine
from urllib.parse import quote_plus

# ---------- DB CONNECTION ----------
username = "postgres"
password = "Anisor@12112002"   # your real password
host = "localhost"
port = "5432"
database = "restaurant_db"

# Encode password safely
engine = create_engine(
    f"postgresql+psycopg2://{username}:{quote_plus(password)}@{host}:{port}/{database}"
)

# ---------- STREAMLIT CONFIG ----------
st.set_page_config(page_title="Restaurant & Consumer Analytics", layout="wide")
st.title("🍴 Restaurant & Consumer Analytics Dashboard")

# ---------- SESSION STATE FOR NAVIGATION ----------
if "page" not in st.session_state:
    st.session_state.page = "Overview"

# ---------- BUTTON NAVIGATION ----------
st.sidebar.subheader("🔎 Navigation")
pages = ["Overview", "Top Cuisines", "Top Restaurants", "Consumer Engagement", "Advanced Analytics", "SQL Playground"]
for page in pages:
    if st.sidebar.button(f"📌 {page}" if page == "Overview" else 
                        f"🍜 {page}" if page == "Top Cuisines" else
                        f"🏆 {page}" if page == "Top Restaurants" else
                        f"👥 {page}" if page == "Consumer Engagement" else
                        f"🧠 {page}" if page == "Advanced Analytics" else
                        f"💻 {page}"):
        st.session_state.page = page

# ----------- City Filter ----------
@st.cache_data
def get_cities():
    get_cities_query = 'SELECT DISTINCT "City" FROM restaurants;'
    cities = pd.read_sql(get_cities_query, engine)
    return cities['City'].tolist()

city_list = get_cities()

# ---------- PAGE COMPONENTS ----------
def show_overview():
    st.subheader("📌 Project Overview")
    st.markdown("""
    This dashboard explores restaurant and consumer data using **PostgreSQL + Python + Streamlit**.  

    🔹 Features:  
    - Explore **top cuisines & restaurants**  
    - Analyze **consumer engagement**  
    - Run **advanced SQL analytics** (CTEs, Window Functions, Views, Functions)  
    """)

def show_top_cuisines():
    query = """
        SELECT "Preferred_Cuisine", COUNT(*) AS total
        FROM consumer_preferences
        GROUP BY "Preferred_Cuisine"
        ORDER BY total DESC LIMIT 10;
    """
    df = pd.read_sql(query, engine)
    st.subheader("🍜 Most Preferred Cuisines")
    st.plotly_chart(px.bar(df, x="Preferred_Cuisine", y="total", 
                          title="Top Cuisines by Popularity"), use_container_width=True)
    st.dataframe(df)

def show_top_restaurants():
    query1 = """
        SELECT r."Name", r."City", AVG(rt."Overall_Rating") AS avgrating
        FROM restaurants r
        JOIN ratings rt ON r."Restaurant_ID" = rt."Restaurant_ID"
        GROUP BY r."Name", r."City"
        ORDER BY avgrating DESC LIMIT 10;
    """
    df = pd.read_sql(query1, engine)
    st.subheader("🏆 Top Rated Restaurants")
    st.plotly_chart(px.bar(df, x="Name", y="avgrating", color="City", 
                          title="Best Restaurants"), use_container_width=True)

    city = st.selectbox("Enter City:", city_list)
    query2 = f"""
        SELECT r."Name", r."City", AVG(rt."Overall_Rating") AS avgrating
        FROM restaurants r
        JOIN ratings rt ON r."Restaurant_ID" = rt."Restaurant_ID"
        WHERE r."City" = '{city}'
        GROUP BY r."Name", r."City"
        ORDER BY avgrating DESC LIMIT 5;
    """
    df2 = pd.read_sql(query2, engine)
    st.dataframe(df2)

def show_consumer_engagement():
    query = """
        SELECT "Consumer_ID", COUNT("Restaurant_ID") AS totalratings
        FROM ratings
        GROUP BY "Consumer_ID"
        ORDER BY totalratings DESC LIMIT 10;
    """
    df = pd.read_sql(query, engine)
    st.subheader("👥 Most Engaged Consumers")
    st.plotly_chart(px.bar(df, x="Consumer_ID", y="totalratings", 
                          title="Top Consumers by Ratings Given"), use_container_width=True)
    st.dataframe(df)

def show_advanced_analytics():
    st.subheader("🧠 Advanced SQL Analytics")

    adv_option = st.selectbox("Choose analysis:", [
        "Restaurant Performance by City Avg (CTE)",
        "Consumer Segmentation by Budget (Window Functions)",
        "Highly Rated Mexican Restaurants (View)"
    ])
    
    if adv_option == "Restaurant Performance by City Avg (CTE)":
        city = st.selectbox("Enter City:", city_list)
        query = f"""
            WITH city_avg AS (
              SELECT "City", AVG("Overall_Rating") AS cityavg
              FROM restaurants r
              JOIN ratings rt ON r."Restaurant_ID" = rt."Restaurant_ID"
              GROUP BY "City"
            )
            SELECT r."Name", r."City", AVG(rt."Overall_Rating") AS avgrating,
                   CASE WHEN AVG(rt."Overall_Rating") >= c.cityavg 
                        THEN 'Above Avg' ELSE 'Below Avg' END AS performance
            FROM restaurants r
            JOIN ratings rt ON r."Restaurant_ID" = rt."Restaurant_ID"
            JOIN city_avg c ON r."City" = c."City"
            WHERE r."City" = '{city}'
            GROUP BY r."Name", r."City", c.cityavg;
        """
        df = pd.read_sql(query, engine)
        st.dataframe(df)

    elif adv_option == "Consumer Segmentation by Budget (Window Functions)":
        query = """
            WITH ranked AS (
                SELECT 
                    c."Consumer_ID", 
                    c."Budget", 
                    COUNT(r."Restaurant_ID") AS totalratings,
                    RANK() OVER (PARTITION BY c."Budget" ORDER BY COUNT(r."Restaurant_ID") DESC) AS rankwithinbudget
                FROM consumers c
                JOIN ratings r ON c."Consumer_ID" = r."Consumer_ID"
                GROUP BY c."Consumer_ID", c."Budget"
            )
            SELECT *
            FROM ranked
            WHERE rankwithinbudget <= 5;
        """
        df = pd.read_sql(query, engine)
        st.plotly_chart(px.bar(df, x="Consumer_ID", y="totalratings", color="Budget", 
                              title="Top Consumers per Budget Segment"), use_container_width=True)
        st.dataframe(df)

    elif adv_option == "Highly Rated Mexican Restaurants (View)":
        try:
            df = pd.read_sql('SELECT * FROM "highlyratedmexicanrestaurants";', engine)
            st.dataframe(df)
        except Exception:
            st.error("⚠️ Please create the view in PostgreSQL first")

def show_sql_playground():
    st.subheader("💻 Run Custom SQL Query")
    user_query = st.text_area("Enter SQL query:")
    if st.button("Run Query"):
        try:
            df = pd.read_sql(user_query, engine)
            st.dataframe(df)
        except Exception as e:
            st.error(f"Error: {e}")

# ---------- MAIN APPLICATION LOGIC ----------
if st.session_state.page == "Overview":
    show_overview()
elif st.session_state.page == "Top Cuisines":
    show_top_cuisines()
elif st.session_state.page == "Top Restaurants":
    show_top_restaurants()
elif st.session_state.page == "Consumer Engagement":
    show_consumer_engagement()
elif st.session_state.page == "Advanced Analytics":
    show_advanced_analytics()
elif st.session_state.page == "SQL Playground":
    show_sql_playground()
