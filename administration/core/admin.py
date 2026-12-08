from django.contrib import admin
from django.contrib.auth.admin import UserAdmin

from .models import Produit, User


@admin.register(User)
class DistriTourUserAdmin(UserAdmin):
    fieldsets = UserAdmin.fieldsets + (
        ('DistriTour', {'fields': ('role', 'adresse', 'lat', 'lng')}),
    )
    add_fieldsets = UserAdmin.add_fieldsets + (
        ('DistriTour', {'fields': ('role', 'adresse', 'lat', 'lng')}),
    )
    list_display = ('username', 'email', 'role', 'is_staff', 'is_active')
    list_filter = UserAdmin.list_filter + ('role',)


@admin.register(Produit)
class ProduitAdmin(admin.ModelAdmin):
    list_display = ('nom', 'prix', 'disponible')
    list_filter = ('disponible',)
    search_fields = ('nom',)