from django.urls import path
from . import views

app_name = 'groups'

urlpatterns = [
    path('', views.GroupListCreateView.as_view(), name='group-list'),
    path('<int:pk>/', views.GroupDetailView.as_view(), name='group-detail'),
]
