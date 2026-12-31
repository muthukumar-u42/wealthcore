/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

/** ADVSP002 input. Registrations and states replace the stored values. */
public record UpdateRegistrationsRequest(String registrations, String states, String user) {
}
