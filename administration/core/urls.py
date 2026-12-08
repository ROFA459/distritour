from django.urls import path

from .views import LoginView, ProduitDetailView, ProduitListView

urlpatterns = [
    path('login/', LoginView.as_view(), name='login'),
    path('produits/', ProduitListView.as_view(), name='produit-list'),
    path('produits/<int:pk>/', ProduitDetailView.as_view(), name='produit-detail'),
]

